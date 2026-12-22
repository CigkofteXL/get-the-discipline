package com.example.get_the_discipline

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.util.Locale
import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

class GtdVpnService : VpnService() {

    private var vpnInterface: ParcelFileDescriptor? = null
    private var readerThread: Thread? = null
    private var executor: ExecutorService? = null
    private val running = AtomicBoolean(false)
    private val writeLock = Any()

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                setShouldRun(this, false)
                stopVpn()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_UPDATE_DOMAINS -> {
                val list = intent.getStringArrayListExtra(EXTRA_DOMAINS)
                if (list != null) {
                    saveBlockedDomains(this, list)
                }
                if (running.get()) {
                    startForegroundNotification()
                }
                return if (running.get()) START_STICKY else START_NOT_STICKY
            }
            ACTION_REFRESH_NOTIFICATION -> {
                if (running.get()) {
                    startForegroundNotification()
                    return START_STICKY
                }
                return START_NOT_STICKY
            }
            else -> {
                val list = intent?.getStringArrayListExtra(EXTRA_DOMAINS)
                if (list != null) {
                    saveBlockedDomains(this, list)
                } else {
                    loadBlockedDomains(this)
                }
                setShouldRun(this, true)
                startVpn()
                return START_STICKY
            }
        }
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        if (shouldRun(this) || StrictModeManager.isEffectivelyLocked(this)) {
            GtdGuardService.scheduleRestore(this, 1000L)
        }
        super.onTaskRemoved(rootIntent)
    }

    override fun onRevoke() {
        setShouldRun(this, false)
        stopVpn()
        super.onRevoke()
    }

    override fun onDestroy() {
        stopVpn()
        super.onDestroy()
    }

    private fun startVpn() {
        startForegroundNotification()
        if (running.get() && vpnInterface != null) {
            isRunning = true
            return
        }

        val builder = Builder()
            .setSession("Get The Discipline")
            .addAddress(VPN_ADDRESS, 32)
            .addDnsServer(VPN_DNS)
            .addRoute(VPN_DNS, 32)
            .setMtu(1500)
            .setBlocking(true)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            builder.setMetered(false)
        }
        try {
            builder.addDisallowedApplication(packageName)
        } catch (_: Exception) {
        }

        val tun = try {
            builder.establish()
        } catch (_: Exception) {
            null
        }

        if (tun == null) {
            stopVpn()
            stopSelf()
            return
        }

        vpnInterface = tun
        running.set(true)
        isRunning = true
        blockedCount.set(0)
        executor?.shutdownNow()
        executor = Executors.newFixedThreadPool(8)

        readerThread = Thread({ runPacketLoop(tun) }, "GtdVpnDnsLoop").apply {
            isDaemon = true
            start()
        }
    }

    private fun stopVpn() {
        running.set(false)
        isRunning = false

        try {
            vpnInterface?.close()
        } catch (_: Exception) {
        }
        vpnInterface = null

        readerThread?.interrupt()
        readerThread = null

        executor?.shutdownNow()
        executor = null

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun startForegroundNotification() {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                NativeL10n.t(this, "Site Engelleyici", "Site Blocker"),
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = NativeL10n.t(
                    this@GtdVpnService,
                    "Yerel DNS tabanlı özel site engelleyici durumu",
                    "Local DNS-based custom site blocker status"
                )
                setShowBadge(false)
            }
            manager?.createNotificationChannel(channel)
        }

        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPending = PendingIntent.getActivity(
            this,
            2001,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val count = blockedDomains.size
        val contentText = NativeL10n.t(
            this,
            "Yerel site engelleyici aktif ($count alan adı)",
            "Local site blocker active ($count domains)"
        )

        val notification = builder
            .setContentTitle("Get The Discipline")
            .setContentText(contentText)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setOngoing(true)
            .setContentIntent(openPending)
            .build()

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (_: Exception) {
        }
    }

    private fun runPacketLoop(tun: ParcelFileDescriptor) {
        val input = FileInputStream(tun.fileDescriptor)
        val output = FileOutputStream(tun.fileDescriptor)
        val buffer = ByteArray(4096)

        while (running.get()) {
            val length = try {
                input.read(buffer)
            } catch (_: Exception) {
                break
            }
            if (length <= 0) continue

            val packet = buffer.copyOf(length)
            val pool = executor ?: break
            try {
                pool.execute {
                    handlePacket(packet, output)
                }
            } catch (_: Exception) {
                break
            }
        }
    }

    private fun handlePacket(packet: ByteArray, output: FileOutputStream) {
        if (packet.size < 20) return
        val version = (packet[0].toInt() ushr 4) and 0x0F
        if (version != 4) return

        val ihl = (packet[0].toInt() and 0x0F) * 4
        if (ihl < 20 || packet.size < ihl + 8 + 12) return

        val protocol = packet[9].toInt() and 0xFF
        if (protocol != 17) return // UDP only

        val srcPort = ((packet[ihl].toInt() and 0xFF) shl 8) or (packet[ihl + 1].toInt() and 0xFF)
        val dstPort = ((packet[ihl + 2].toInt() and 0xFF) shl 8) or (packet[ihl + 3].toInt() and 0xFF)
        if (dstPort != 53) return

        val udpLength = ((packet[ihl + 4].toInt() and 0xFF) shl 8) or (packet[ihl + 5].toInt() and 0xFF)
        val availableDns = packet.size - ihl - 8
        val dnsLength = minOf(udpLength - 8, availableDns)
        if (dnsLength < 12) return

        val srcIp = packet.copyOfRange(12, 16)
        val dstIp = packet.copyOfRange(16, 20)
        val dnsQuery = packet.copyOfRange(ihl + 8, ihl + 8 + dnsLength)

        val domain = extractQueryDomain(dnsQuery)
        val dnsReply = if (domain != null && isDomainBlocked(domain)) {
            blockedCount.incrementAndGet()
            buildNxDomainResponse(dnsQuery)
        } else {
            forwardDnsQuery(dnsQuery)
        } ?: return

        val responsePacket = buildIpv4UdpPacket(
            srcIp = dstIp,
            dstIp = srcIp,
            srcPort = dstPort,
            dstPort = srcPort,
            payload = dnsReply
        )

        synchronized(writeLock) {
            if (!running.get()) return
            try {
                output.write(responsePacket)
            } catch (_: Exception) {
            }
        }
    }

    private fun extractQueryDomain(dns: ByteArray): String? {
        if (dns.size < 13) return null
        val sb = StringBuilder()
        var offset = 12
        while (offset < dns.size) {
            val len = dns[offset].toInt() and 0xFF
            if (len == 0) break
            if ((len and 0xC0) != 0) return null
            if (offset + 1 + len > dns.size) return null
            if (sb.isNotEmpty()) sb.append('.')
            for (i in 1..len) {
                sb.append((dns[offset + i].toInt() and 0xFF).toChar())
            }
            offset += 1 + len
        }
        val result = sb.toString().lowercase(Locale.US).trim('.')
        return if (result.isEmpty()) null else result
    }

    private fun buildNxDomainResponse(query: ByteArray): ByteArray {
        var offset = 12
        while (offset < query.size) {
            val len = query[offset].toInt() and 0xFF
            if (len == 0) {
                offset += 1
                break
            }
            if ((len and 0xC0) != 0 || offset + 1 + len > query.size) {
                offset = query.size
                break
            }
            offset += 1 + len
        }
        val questionEnd = if (offset + 4 <= query.size) offset + 4 else query.size
        val response = query.copyOf(questionEnd)
        // QR = 1, AA = 0, TC = 0, RD = copied from query
        response[2] = (0x80 or (query[2].toInt() and 0x01)).toByte()
        // RA = 1, RCODE = 3 (NXDOMAIN)
        response[3] = 0x83.toByte()
        // QDCOUNT = 1, ANCOUNT = 0, NSCOUNT = 0, ARCOUNT = 0
        response[4] = 0
        response[5] = if (questionEnd > 12) 1 else 0
        response[6] = 0
        response[7] = 0
        response[8] = 0
        response[9] = 0
        response[10] = 0
        response[11] = 0
        return response
    }

    private fun forwardDnsQuery(query: ByteArray): ByteArray? {
        for (upstream in UPSTREAM_DNS_LIST) {
            var socket: DatagramSocket? = null
            try {
                socket = DatagramSocket()
                if (!protect(socket)) {
                    socket.close()
                    continue
                }
                socket.soTimeout = 1800
                val address = InetAddress.getByName(upstream)
                val outPacket = DatagramPacket(query, query.size, address, 53)
                socket.send(outPacket)

                val replyBuf = ByteArray(1500)
                val inPacket = DatagramPacket(replyBuf, replyBuf.size)
                socket.receive(inPacket)
                return replyBuf.copyOf(inPacket.length)
            } catch (_: Exception) {
            } finally {
                try {
                    socket?.close()
                } catch (_: Exception) {
                }
            }
        }
        return null
    }

    private fun buildIpv4UdpPacket(
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        payload: ByteArray
    ): ByteArray {
        val totalLength = 20 + 8 + payload.size
        val udpLength = 8 + payload.size
        val out = ByteArray(totalLength)

        // IPv4 Header (20 bytes)
        out[0] = 0x45
        out[1] = 0x00
        out[2] = (totalLength ushr 8).toByte()
        out[3] = (totalLength and 0xFF).toByte()
        out[4] = 0x00
        out[5] = 0x00
        out[6] = 0x40 // Don't fragment
        out[7] = 0x00
        out[8] = 64 // TTL
        out[9] = 17 // UDP
        out[10] = 0x00
        out[11] = 0x00
        System.arraycopy(srcIp, 0, out, 12, 4)
        System.arraycopy(dstIp, 0, out, 16, 4)

        var sum = 0
        var i = 0
        while (i < 20) {
            val word = ((out[i].toInt() and 0xFF) shl 8) or (out[i + 1].toInt() and 0xFF)
            sum += word
            i += 2
        }
        while ((sum ushr 16) != 0) {
            sum = (sum and 0xFFFF) + (sum ushr 16)
        }
        val checksum = sum.inv() and 0xFFFF
        out[10] = (checksum ushr 8).toByte()
        out[11] = (checksum and 0xFF).toByte()

        // UDP Header (8 bytes; checksum 0 is valid for IPv4 per RFC 768)
        out[20] = (srcPort ushr 8).toByte()
        out[21] = (srcPort and 0xFF).toByte()
        out[22] = (dstPort ushr 8).toByte()
        out[23] = (dstPort and 0xFF).toByte()
        out[24] = (udpLength ushr 8).toByte()
        out[25] = (udpLength and 0xFF).toByte()
        out[26] = 0x00
        out[27] = 0x00

        System.arraycopy(payload, 0, out, 28, payload.size)
        return out
    }

    companion object {
        const val ACTION_START = "com.example.get_the_discipline.VPN_START"
        const val ACTION_STOP = "com.example.get_the_discipline.VPN_STOP"
        const val ACTION_UPDATE_DOMAINS = "com.example.get_the_discipline.VPN_UPDATE_DOMAINS"
        const val ACTION_REFRESH_NOTIFICATION = "com.example.get_the_discipline.VPN_REFRESH_NOTIF"
        const val EXTRA_DOMAINS = "domains"

        private const val PREFS_NAME = "gtd_native_prefs"
        private const val KEY_BLOCKED_DOMAINS = "blocked_domains"
        private const val KEY_VPN_SHOULD_RUN = "vpn_should_run"
        private const val CHANNEL_ID = "gtd_vpn"
        private const val NOTIFICATION_ID = 2001
        private const val VPN_ADDRESS = "10.215.173.1"
        private const val VPN_DNS = "10.215.173.2"
        private val UPSTREAM_DNS_LIST = arrayOf("1.1.1.1", "8.8.8.8")

        @Volatile
        var isRunning: Boolean = false
            private set

        val blockedCount = AtomicInteger(0)
        private val blockedDomains = CopyOnWriteArraySet<String>()

        fun shouldRun(context: Context): Boolean =
            context.applicationContext
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_VPN_SHOULD_RUN, false)

        fun setShouldRun(context: Context, value: Boolean) {
            context.applicationContext
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_VPN_SHOULD_RUN, value)
                .apply()
        }

        fun startIfPrepared(context: Context): Boolean {
            val appCtx = context.applicationContext
            if (VpnService.prepare(appCtx) != null) return false
            loadBlockedDomains(appCtx)
            val intent = Intent(appCtx, GtdVpnService::class.java).apply {
                action = ACTION_START
            }
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    appCtx.startForegroundService(intent)
                } else {
                    appCtx.startService(intent)
                }
                true
            } catch (_: Exception) {
                false
            }
        }

        fun normalizeDomain(raw: String): String {
            var value = raw.trim().lowercase(Locale.US)
            value = value.removePrefix("https://").removePrefix("http://")
            val slashIdx = value.indexOf('/')
            if (slashIdx != -1) value = value.substring(0, slashIdx)
            val colonIdx = value.indexOf(':')
            if (colonIdx != -1) value = value.substring(0, colonIdx)
            value = value.removePrefix("www.").trim('.')
            return value
        }

        fun saveBlockedDomains(context: Context, domains: Collection<String>) {
            val cleaned = domains.map(::normalizeDomain).filter { it.isNotEmpty() }.toSet()
            blockedDomains.clear()
            blockedDomains.addAll(cleaned)
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putStringSet(KEY_BLOCKED_DOMAINS, cleaned)
                .apply()
        }

        fun loadBlockedDomains(context: Context) {
            val saved = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getStringSet(KEY_BLOCKED_DOMAINS, emptySet())
                ?: emptySet()
            blockedDomains.clear()
            blockedDomains.addAll(saved.map(::normalizeDomain).filter { it.isNotEmpty() })
        }

        private fun isDomainBlocked(domain: String): Boolean {
            for (blocked in blockedDomains) {
                if (domain == blocked || domain.endsWith(".$blocked")) {
                    return true
                }
            }
            return false
        }
    }
}
