package com.example.get_the_discipline

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.ActivityManager
import android.app.StatusBarManager
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.net.Uri
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var methodChannel: MethodChannel? = null
    private var pendingOpenPanic: Boolean = false
    private var pendingVpnResult: MethodChannel.Result? = null
    private var pendingVpnDomains: ArrayList<String>? = null
    private var pendingNotifResult: MethodChannel.Result? = null
    private var pendingAdminResult: MethodChannel.Result? = null
    private var pendingExportResult: MethodChannel.Result? = null
    private var pendingExportContent: String? = null
    private var pendingImportResult: MethodChannel.Result? = null
    private val bgExecutor = Executors.newSingleThreadExecutor()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (isPanicIntent(intent)) {
            pendingOpenPanic = true
            intent?.removeExtra(EXTRA_OPEN_PANIC)
        }
        updateProtectionRuntimeState()
    }

    override fun onResume() {
        super.onResume()
        updateProtectionRuntimeState()
    }

    override fun onPause() {
        updateProtectionRuntimeState()
        super.onPause()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (isPanicIntent(intent)) {
            intent.removeExtra(EXTRA_OPEN_PANIC)
            val ch = methodChannel
            if (ch != null) {
                runOnUiThread {
                    try {
                        ch.invokeMethod("openPanic", null)
                    } catch (_: Exception) {
                        pendingOpenPanic = true
                    }
                }
            } else {
                pendingOpenPanic = true
            }
        }
    }

    private fun isPanicIntent(intent: Intent?): Boolean {
        if (intent == null) return false
        return intent.action == ACTION_OPEN_PANIC ||
            intent.getBooleanExtra(EXTRA_OPEN_PANIC, false)
    }

    private fun updateExcludeFromRecents() {
        val shouldExclude = StrictModeManager.isEffectivelyLocked(this) ||
            GtdVpnService.isRunning ||
            GtdVpnService.shouldRun(this)
        try {
            val am = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
            am?.appTasks?.forEach { task ->
                task.setExcludeFromRecents(shouldExclude)
            }
        } catch (_: Exception) {
        }
    }

    private fun updateProtectionRuntimeState() {
        GtdGuardService.sync(this)
        updateExcludeFromRecents()
    }

    override fun onDestroy() {
        methodChannel = null
        bgExecutor.shutdownNow()
        super.onDestroy()
    }

    @SuppressLint("BatteryLife")
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "setLanguageCode" -> {
                    val code = call.argument<String>("code") ?: "system"
                    NativeL10n.setLanguageCode(this, code)
                    if (GtdVpnService.isRunning) {
                        val refreshIntent = Intent(this, GtdVpnService::class.java).apply {
                            action = GtdVpnService.ACTION_REFRESH_NOTIFICATION
                        }
                        try {
                            startService(refreshIntent)
                        } catch (_: Exception) {
                        }
                    }
                    GtdGuardService.sync(this)
                    result.success(true)
                }

                "exportBackupFile" -> {
                    val fileName = call.argument<String>("fileName")?.trim().orEmpty()
                        .ifEmpty { "gtd-backup.json" }
                    val content = call.argument<String>("content") ?: ""
                    if (content.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/json"
                        putExtra(Intent.EXTRA_TITLE, fileName)
                    }
                    try {
                        pendingExportResult?.success(false)
                        pendingExportResult = result
                        pendingExportContent = content
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, REQ_EXPORT_BACKUP)
                    } catch (_: Exception) {
                        pendingExportResult = null
                        pendingExportContent = null
                        result.success(false)
                    }
                }

                "importBackupFile" -> {
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                        putExtra(
                            Intent.EXTRA_MIME_TYPES,
                            arrayOf(
                                "application/json",
                                "text/plain",
                                "application/octet-stream"
                            )
                        )
                    }
                    try {
                        pendingImportResult?.success(null)
                        pendingImportResult = result
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, REQ_IMPORT_BACKUP)
                    } catch (_: Exception) {
                        pendingImportResult = null
                        result.success(null)
                    }
                }

                "consumeInitialPanicRequest", "consumePendingPanicLaunch" -> {
                    val value = pendingOpenPanic
                    pendingOpenPanic = false
                    result.success(value)
                }

                "requestAddPanicTile" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        val sbm = getSystemService(StatusBarManager::class.java)
                        if (sbm != null) {
                            try {
                                sbm.requestAddTileService(
                                    ComponentName(this, GtdPanicTileService::class.java),
                                    NativeL10n.t(this, "GTD Kriz Modu", "GTD Panic Mode"),
                                    Icon.createWithResource(this, R.drawable.ic_qs_panic),
                                    mainExecutor
                                ) { statusCode ->
                                    val ok = statusCode ==
                                        StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ADDED ||
                                        statusCode ==
                                        StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ALREADY_ADDED
                                    result.success(ok)
                                }
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    } else {
                        result.success(false)
                    }
                }

                "startVpn" -> {
                    val rawList = call.argument<List<*>>("domains") ?: emptyList<Any>()
                    val domains = ArrayList(rawList.map { it.toString() })
                    GtdVpnService.saveBlockedDomains(this, domains)

                    val prepareIntent = VpnService.prepare(this)
                    if (prepareIntent == null) {
                        launchVpnService(domains)
                        updateProtectionRuntimeState()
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
                    if (StrictModeManager.isEffectivelyLocked(this)) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    GtdVpnService.setShouldRun(this, false)
                    val stopIntent = Intent(this, GtdVpnService::class.java).apply {
                        action = GtdVpnService.ACTION_STOP
                    }
                    try {
                        startService(stopIntent)
                    } catch (_: Exception) {
                    }
                    updateProtectionRuntimeState()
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

                "openVpnSettings" -> {
                    val opened = try {
                        startActivity(Intent(Settings.ACTION_VPN_SETTINGS))
                        true
                    } catch (_: Exception) {
                        try {
                            startActivity(Intent(Settings.ACTION_WIRELESS_SETTINGS))
                            true
                        } catch (_: Exception) {
                            false
                        }
                    }
                    result.success(opened)
                }

                "openExternalUrl" -> {
                    val rawUrl = call.argument<String>("url")?.trim().orEmpty()
                    val opened = if (rawUrl.startsWith("https://") || rawUrl.startsWith("http://")) {
                        try {
                            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(rawUrl)))
                            true
                        } catch (_: Exception) {
                            false
                        }
                    } else {
                        false
                    }
                    result.success(opened)
                }

                "getAppVersion" -> {
                    try {
                        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            packageManager.getPackageInfo(
                                packageName,
                                PackageManager.PackageInfoFlags.of(0)
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            packageManager.getPackageInfo(packageName, 0)
                        }
                        val versionName = info.versionName ?: "1.5.2"
                        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            info.longVersionCode
                        } else {
                            @Suppress("DEPRECATION")
                            info.versionCode.toLong()
                        }
                        result.success(
                            mapOf(
                                "versionName" to versionName,
                                "versionCode" to versionCode
                            )
                        )
                    } catch (_: Exception) {
                        result.success(
                            mapOf(
                                "versionName" to "1.5.2",
                                "versionCode" to 12L
                            )
                        )
                    }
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
                        ?: NativeL10n.t(
                            this,
                            "Hatırlatıcı bildirimleri sorunsuz çalışıyor.",
                            "Reminder notifications are working properly."
                        )
                    val shown = ReminderScheduler.showNotification(this, 1999, title, body)
                    result.success(shown)
                }

                "scheduleFocusNotification" -> {
                    val delaySeconds = call.argument<Int>("delaySeconds") ?: 60
                    val minutes = call.argument<Int>("minutes") ?: 25
                    ReminderScheduler.scheduleFocusNotification(this, delaySeconds, minutes)
                    result.success(true)
                }

                "cancelFocusNotification" -> {
                    ReminderScheduler.cancelFocusNotification(this)
                    result.success(true)
                }

                // ==================== BATTERY OPTIMIZATION ====================
                "isIgnoringBatteryOptimizations" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                        result.success(true)
                    } else {
                        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
                        result.success(pm?.isIgnoringBatteryOptimizations(packageName) == true)
                    }
                }

                "requestIgnoreBatteryOptimizations" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                        result.success(true)
                        return@setMethodCallHandler
                    }
                    val opened = try {
                        val intent = Intent(
                            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                        true
                    } catch (_: Exception) {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                            )
                            true
                        } catch (_: Exception) {
                            try {
                                startActivity(
                                    Intent(
                                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                        Uri.parse("package:$packageName")
                                    )
                                )
                                true
                            } catch (_: Exception) {
                                false
                            }
                        }
                    }
                    result.success(opened)
                }

                // ==================== STRICT MODE ====================
                "getStrictModeStatus" -> {
                    updateProtectionRuntimeState()
                    result.success(StrictModeManager.getStatusMap(this))
                }

                "syncStrictSchedules" -> {
                    val ok = StrictModeManager.syncSchedules(
                        this,
                        call.argument<String>("schedulesJson") ?: "[]"
                    )
                    updateProtectionRuntimeState()
                    result.success(ok)
                }

                "requestDeviceAdmin" -> {
                    if (StrictModeManager.isDeviceAdminActive(this)) {
                        result.success(true)
                        return@setMethodCallHandler
                    }
                    val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                        putExtra(
                            DevicePolicyManager.EXTRA_DEVICE_ADMIN,
                            StrictModeManager.adminComponent(this@MainActivity)
                        )
                        putExtra(
                            DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                            getString(R.string.device_admin_description)
                        )
                    }
                    try {
                        pendingAdminResult?.success(false)
                        pendingAdminResult = result
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, REQ_ADMIN)
                    } catch (_: Exception) {
                        pendingAdminResult = null
                        result.success(false)
                    }
                }

                "removeDeviceAdmin" -> {
                    result.success(StrictModeManager.removeDeviceAdmin(this))
                }

                "openDeviceAdminSettings" -> {
                    val opened = try {
                        val intent = Intent().apply {
                            component = ComponentName(
                                "com.android.settings",
                                "com.android.settings.DeviceAdminSettings"
                            )
                        }
                        startActivity(intent)
                        true
                    } catch (_: Exception) {
                        try {
                            startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
                            true
                        } catch (_: Exception) {
                            false
                        }
                    }
                    result.success(opened)
                }

                "openAccessibilitySettings" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }

                "openAppDetailsSettings" -> {
                    try {
                        val intent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }

                "enableStrictMode" -> {
                    val ok = StrictModeManager.enableStrictMode(this)
                    updateProtectionRuntimeState()
                    result.success(ok)
                }

                "requestStrictUnlock" -> {
                    val ok = StrictModeManager.requestUnlock(this)
                    updateProtectionRuntimeState()
                    result.success(ok)
                }

                "cancelStrictUnlock" -> {
                    val ok = StrictModeManager.cancelUnlock(this)
                    updateProtectionRuntimeState()
                    result.success(ok)
                }

                "setStrictCooldown" -> {
                    val minutes = call.argument<Int>("minutes") ?: 720
                    result.success(StrictModeManager.setCooldownMinutes(this, minutes))
                }

                "setStrictBlockSettings" -> {
                    val block = call.argument<Boolean>("block") ?: true
                    result.success(StrictModeManager.setBlockSettings(this, block))
                }

                "addBlockedPackage" -> {
                    val pkg = call.argument<String>("package") ?: ""
                    val ok = StrictModeManager.addBlockedPackage(this, pkg)
                    if (ok) GtdGuardService.sync(this)
                    result.success(ok)
                }

                "removeBlockedPackage" -> {
                    val pkg = call.argument<String>("package") ?: ""
                    val ok = StrictModeManager.removeBlockedPackage(this, pkg)
                    if (ok) GtdGuardService.sync(this)
                    result.success(ok)
                }

                "getInstalledApps" -> {
                    bgExecutor.execute {
                        val apps = StrictModeManager.getInstalledApps(this)
                        runOnUiThread {
                            result.success(apps)
                        }
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun launchVpnService(domains: ArrayList<String>) {
        GtdVpnService.setShouldRun(this, true)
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
                updateProtectionRuntimeState()
                res?.success(true)
            } else {
                res?.success(false)
            }
            return
        }
        if (requestCode == REQ_ADMIN) {
            val res = pendingAdminResult
            pendingAdminResult = null
            res?.success(StrictModeManager.isDeviceAdminActive(this))
            return
        }
        if (requestCode == REQ_EXPORT_BACKUP) {
            val res = pendingExportResult
            val content = pendingExportContent
            pendingExportResult = null
            pendingExportContent = null
            val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (uri == null || content == null) {
                res?.success(false)
                return
            }
            bgExecutor.execute {
                val ok = try {
                    contentResolver.openOutputStream(uri, "wt")?.use { out ->
                        out.write(content.toByteArray(Charsets.UTF_8))
                        out.flush()
                        true
                    } ?: false
                } catch (_: Exception) {
                    try {
                        contentResolver.openOutputStream(uri)?.use { out ->
                            out.write(content.toByteArray(Charsets.UTF_8))
                            out.flush()
                            true
                        } ?: false
                    } catch (_: Exception) {
                        false
                    }
                }
                runOnUiThread {
                    res?.success(ok)
                }
            }
            return
        }
        if (requestCode == REQ_IMPORT_BACKUP) {
            val res = pendingImportResult
            pendingImportResult = null
            val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (uri == null) {
                res?.success(null)
                return
            }
            bgExecutor.execute {
                val text = try {
                    contentResolver.openInputStream(uri)?.use { input ->
                        val bytes = input.readBytes()
                        if (bytes.size > MAX_BACKUP_BYTES) null else String(bytes, Charsets.UTF_8)
                    }
                } catch (_: Exception) {
                    null
                }
                runOnUiThread {
                    res?.success(text)
                }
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
        const val ACTION_OPEN_PANIC = "com.haduva.gtd.OPEN_PANIC"
        const val EXTRA_OPEN_PANIC = "open_panic"
        private const val REQ_VPN = 4101
        private const val REQ_NOTIF = 4102
        private const val REQ_ADMIN = 4103
        private const val REQ_EXPORT_BACKUP = 4104
        private const val REQ_IMPORT_BACKUP = 4105
        private const val MAX_BACKUP_BYTES = 5 * 1024 * 1024
    }
}
