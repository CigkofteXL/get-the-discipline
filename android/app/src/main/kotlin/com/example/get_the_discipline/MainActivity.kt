package com.example.get_the_discipline

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.VpnService
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingVpnResult: MethodChannel.Result? = null
    private var pendingVpnDomains: ArrayList<String>? = null
    private var pendingNotifResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startVpn" -> {
                        val rawList = call.argument<List<*>>("domains") ?: emptyList<Any>()
                        val domains = ArrayList(rawList.map { it.toString() })
                        GtdVpnService.saveBlockedDomains(this, domains)

                        val prepareIntent = VpnService.prepare(this)
                        if (prepareIntent == null) {
                            launchVpnService(domains)
                            result.success(true)
                        } else {
                            pendingVpnResult?.success(false)
                            pendingVpnResult = result
                            pendingVpnDomains = domains
                            @Suppress("DEPRECATION")
                            startActivityForResult(prepareIntent, REQ_VPN)
                        }
                    }

                    "stopVpn" -> {
                        val stopIntent = Intent(this, GtdVpnService::class.java).apply {
                            action = GtdVpnService.ACTION_STOP
                        }
                        try {
                            startService(stopIntent)
                        } catch (_: Exception) {
                        }
                        result.success(true)
                    }

                    "updateBlockedDomains" -> {
                        val rawList = call.argument<List<*>>("domains") ?: emptyList<Any>()
                        val domains = ArrayList(rawList.map { it.toString() })
                        GtdVpnService.saveBlockedDomains(this, domains)
                        if (GtdVpnService.isRunning) {
                            val updateIntent = Intent(this, GtdVpnService::class.java).apply {
                                action = GtdVpnService.ACTION_UPDATE_DOMAINS
                                putStringArrayListExtra(GtdVpnService.EXTRA_DOMAINS, domains)
                            }
                            try {
                                startService(updateIntent)
                            } catch (_: Exception) {
                            }
                        }
                        result.success(true)
                    }

                    "getVpnStatus" -> {
                        result.success(
                            mapOf(
                                "running" to GtdVpnService.isRunning,
                                "blockedCount" to GtdVpnService.blockedCount.get()
                            )
                        )
                    }

                    "hasNotificationPermission" -> {
                        result.success(ReminderScheduler.hasNotificationPermission(this))
                    }

                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                            ReminderScheduler.hasNotificationPermission(this)
                        ) {
                            result.success(true)
                        } else {
                            pendingNotifResult?.success(false)
                            pendingNotifResult = result
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_NOTIF
                            )
                        }
                    }

                    "syncReminders" -> {
                        val json = call.argument<String>("remindersJson") ?: "[]"
                        ReminderScheduler.syncReminders(this, json)
                        result.success(true)
                    }

                    "sendTestNotification" -> {
                        val title = call.argument<String>("title") ?: "Get The Discipline"
                        val body = call.argument<String>("body")
                            ?: "Hatırlatıcı bildirimleri sorunsuz çalışıyor."
                        val shown = ReminderScheduler.showNotification(this, 1999, title, body)
                        result.success(shown)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun launchVpnService(domains: ArrayList<String>) {
        val intent = Intent(this, GtdVpnService::class.java).apply {
            action = GtdVpnService.ACTION_START
            putStringArrayListExtra(GtdVpnService.EXTRA_DOMAINS, domains)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQ_VPN) {
            val res = pendingVpnResult
            val domains = pendingVpnDomains ?: arrayListOf()
            pendingVpnResult = null
            pendingVpnDomains = null
            if (resultCode == Activity.RESULT_OK) {
                launchVpnService(domains)
                res?.success(true)
            } else {
                res?.success(false)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (requestCode == REQ_NOTIF) {
            val res = pendingNotifResult
            pendingNotifResult = null
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            res?.success(granted)
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    companion object {
        private const val CHANNEL = "gtd/native"
        private const val REQ_VPN = 4101
        private const val REQ_NOTIF = 4102
    }
}
