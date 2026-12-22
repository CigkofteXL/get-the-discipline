package com.example.get_the_discipline

import android.accessibilityservice.AccessibilityService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Toast
import java.util.Locale

class GtdAccessibilityService : AccessibilityService() {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var lastActionAt = 0L
    private var lastTamperAt = 0L
    private var lastScanAt = 0L
    private var lastToastAt = 0L
    private var lastGuardSyncAt = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        isRunning = true
        GtdGuardService.sync(this)
    }

    override fun onUnbind(intent: android.content.Intent?): Boolean {
        isRunning = false
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        isRunning = false
        super.onDestroy()
    }

    override fun onInterrupt() {
        // No-op
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val pkg = event.packageName?.toString()?.trim()?.lowercase(Locale.US) ?: return
        if (pkg.isEmpty() || pkg == packageName.lowercase(Locale.US)) return

        val now = System.currentTimeMillis()
        val locked = StrictModeManager.isEffectivelyLocked(this)
        if (!locked) {
            if (GtdGuardService.isRunning) {
                GtdGuardService.sync(this)
            }
            return
        }

        if (!GtdGuardService.isRunning && now - lastGuardSyncAt > 15_000L) {
            lastGuardSyncAt = now
            GtdGuardService.sync(this)
        }

        // 1. Blocked escape apps (browsers, VPNs, social media, etc.)
        if (pkg in StrictModeManager.getBlockedPackages(this)) {
            if (now - lastActionAt < 750L) return
            lastActionAt = now
            StrictModeManager.incrementBlockedEvents(this)
            performGlobalAction(GLOBAL_ACTION_HOME)
            showRateLimitedToast(
                now,
                buildLockedMessage(
                    NativeL10n.t(this, "Bu uygulama kilitli.", "This app is locked.")
                )
            )
            return
        }

        // 2. Settings / package installer tamper protection
        if (!StrictModeManager.getBlockSettings(this)) return
        if (pkg !in SETTINGS_PACKAGES) return

        val isContentEvent = event.eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        if (isContentEvent && now - lastScanAt < 220L) return
        lastScanAt = now

        val className = event.className?.toString()?.lowercase(Locale.US).orEmpty()
        val combined = StringBuilder(512)

        for (t in event.text) {
            if (t != null && combined.length < MAX_TEXT_CHARS) {
                combined.append(' ').append(t)
            }
        }
        event.contentDescription?.let {
            if (combined.length < MAX_TEXT_CHARS) {
                combined.append(' ').append(it)
            }
        }

        val root = try {
            rootInActiveWindow
        } catch (_: Exception) {
            null
        }
        if (root != null) {
            val counter = IntArray(1)
            collectNodeText(root, combined, 0, counter)
            safeRecycle(root)
        }

        val normalized = normalizeText(combined.toString())

        // Prevent changing system clock while an unlock countdown or scheduled lock is active
        if (StrictModeManager.isUnlockCountdownActive(this) ||
            StrictModeManager.isScheduledLockActive(this)
        ) {
            val isDateTimeClass = className.contains("datetime") ||
                className.contains("dateandtime")
            val isDateTimeText = DATE_TIME_KEYWORDS.any { normalized.contains(it) }
            if (isDateTimeClass || isDateTimeText) {
                blockTamper(
                    now,
                    buildLockedMessage(
                        NativeL10n.t(
                            this,
                            "Koruma aktifken tarih ve saat değiştirilemez.",
                            "Date and time cannot be changed while protection is active."
                        )
                    )
                )
                return
            }
        }

        val mentionsApp = APP_MARKERS.any { normalized.contains(it) }
        if (!mentionsApp) return

        val isInstallerPkg = pkg.contains("packageinstaller")
        val hasTamperKeyword = TAMPER_KEYWORDS.any { normalized.contains(it) }
        if (isInstallerPkg || hasTamperKeyword) {
            blockTamper(
                now,
                buildLockedMessage(
                    NativeL10n.t(this, "Katı Mod aktif.", "Strict Mode is active.")
                )
            )
        }
    }

    private fun blockTamper(now: Long, message: String) {
        if (now - lastActionAt < 700L) return
        val repeated = (now - lastTamperAt) < 2000L
        lastActionAt = now
        lastTamperAt = now
        StrictModeManager.incrementBlockedEvents(this)
        performGlobalAction(if (repeated) GLOBAL_ACTION_HOME else GLOBAL_ACTION_BACK)
        showRateLimitedToast(now, message)
    }

    private fun buildLockedMessage(prefix: String): String {
        val en = NativeL10n.isEnglish(this)
        if (StrictModeManager.isManualLocked(this)) {
            val remaining = StrictModeManager.formatRemaining(this)
            return if (remaining.isNotEmpty()) {
                if (en) "$prefix Unlocks in $remaining." else "$prefix Açılmaya $remaining kaldı."
            } else {
                if (en) {
                    "$prefix Start the unlock cooldown in the app to disable."
                } else {
                    "$prefix Kapatmak için uygulamadan soğuma süresini başlat."
                }
            }
        }
        val activeSchedule = StrictModeManager.findActiveSchedule(this)
        if (activeSchedule != null) {
            return if (en) {
                "$prefix Scheduled lock (${activeSchedule.name}) is active until ${activeSchedule.endLabel}."
            } else {
                "$prefix Planlı kilit (${activeSchedule.name}) ${activeSchedule.endLabel}'e kadar aktif."
            }
        }
        return if (en) "$prefix Strict Mode is active." else "$prefix Katı Mod aktif."
    }

    private fun showRateLimitedToast(now: Long, message: String) {
        if (now - lastToastAt < 2500L) return
        lastToastAt = now
        mainHandler.post {
            Toast.makeText(applicationContext, message, Toast.LENGTH_SHORT).show()
        }
    }

    private fun collectNodeText(
        node: AccessibilityNodeInfo,
        out: StringBuilder,
        depth: Int,
        visited: IntArray
    ) {
        if (depth > MAX_DEPTH || visited[0] >= MAX_NODES || out.length >= MAX_TEXT_CHARS) return
        visited[0] += 1

        node.text?.let {
            if (it.isNotEmpty() && out.length < MAX_TEXT_CHARS) {
                out.append(' ').append(it)
            }
        }
        node.contentDescription?.let {
            if (it.isNotEmpty() && out.length < MAX_TEXT_CHARS) {
                out.append(' ').append(it)
            }
        }

        val childCount = node.childCount
        for (i in 0 until childCount) {
            if (visited[0] >= MAX_NODES || out.length >= MAX_TEXT_CHARS) break
            val child = try {
                node.getChild(i)
            } catch (_: Exception) {
                null
            } ?: continue
            collectNodeText(child, out, depth + 1, visited)
            safeRecycle(child)
        }
    }

    private fun safeRecycle(node: AccessibilityNodeInfo) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            try {
                @Suppress("DEPRECATION")
                node.recycle()
            } catch (_: Exception) {
            }
        }
    }

    private fun normalizeText(raw: String): String {
        val lower = raw.lowercase(TR_LOCALE)
        val sb = StringBuilder(lower.length)
        for (ch in lower) {
            sb.append(
                when (ch) {
                    'ı' -> 'i'
                    'ğ' -> 'g'
                    'ü' -> 'u'
                    'ş' -> 's'
                    'ö' -> 'o'
                    'ç' -> 'c'
                    else -> ch
                }
            )
        }
        return sb.toString()
    }

    companion object {
        private val TR_LOCALE: Locale = Locale.forLanguageTag("tr")
        private const val MAX_DEPTH = 12
        private const val MAX_NODES = 90
        private const val MAX_TEXT_CHARS = 2000

        @Volatile
        var isRunning: Boolean = false
            private set

        private val SETTINGS_PACKAGES = setOf(
            "com.android.settings",
            "com.google.android.packageinstaller",
            "com.android.packageinstaller",
            "com.samsung.android.packageinstaller",
            "com.miui.securitycenter",
            "com.miui.packageinstaller",
            "com.coloros.safecenter",
            "com.oplus.safecenter",
            "com.huawei.systemmanager",
            "com.oneplus.security",
            "com.vivo.permissionmanager",
            "com.transsion.phonemaster"
        )

        private val APP_MARKERS = arrayOf(
            "get the discipline",
            "get_the_discipline",
            "com.haduva.gtd",
            "com.example.get_the_discipline"
        )

        private val TAMPER_KEYWORDS = arrayOf(
            "kaldir",
            "uninstall",
            "durmaya zorla",
            "durdurmaya zorla",
            "force stop",
            "verileri temizle",
            "verileri sil",
            "tum verileri",
            "clear data",
            "clear storage",
            "devre disi",
            "etkisizlestir",
            "deactivate",
            "cihaz yoneticisi",
            "yonetici uygulamasi",
            "device admin",
            "erisilebilirlik",
            "accessibility",
            "baglantiyi kes",
            "vpn profilini sil",
            "disconnect"
        )

        private val DATE_TIME_KEYWORDS = arrayOf(
            "saati otomatik",
            "otomatik tarih",
            "zaman dilimini otomatik",
            "automatic date",
            "set time automatically",
            "tarihi ayarla",
            "saati ayarla",
            "set date",
            "set time"
        )
    }
}
