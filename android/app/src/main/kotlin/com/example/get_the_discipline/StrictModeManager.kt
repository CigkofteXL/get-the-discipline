package com.example.get_the_discipline

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import java.util.Locale

object StrictModeManager {
    private const val PREFS_NAME = "gtd_native_prefs"
    private const val KEY_ENABLED = "strict_enabled"
    private const val KEY_COOLDOWN_MINUTES = "strict_cooldown_minutes"
    private const val KEY_UNLOCK_AT = "strict_unlock_at"
    private const val KEY_BLOCK_SETTINGS = "strict_block_settings"
    private const val KEY_BLOCKED_PACKAGES = "strict_blocked_packages"
    private const val KEY_BLOCKED_EVENTS = "strict_blocked_events"

    private const val DEFAULT_COOLDOWN_MINUTES = 720 // 12 saat

    private val PROTECTED_SYSTEM_PACKAGES = setOf(
        "android",
        "com.android.systemui",
        "com.android.settings",
        "com.android.phone",
        "com.android.server.telecom",
        "com.google.android.dialer",
        "com.samsung.android.dialer",
        "com.google.android.packageinstaller",
        "com.android.packageinstaller"
    )

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun adminComponent(context: Context): ComponentName =
        ComponentName(context, GtdDeviceAdminReceiver::class.java)

    fun isDeviceAdminActive(context: Context): Boolean {
        val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
            ?: return false
        return dpm.isAdminActive(adminComponent(context))
    }

    fun isAccessibilityEnabled(context: Context): Boolean {
        if (GtdAccessibilityService.isRunning) return true
        val enabled = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        val fullName = "${context.packageName}/${GtdAccessibilityService::class.java.name}"
        val shortName = "${context.packageName}/.${GtdAccessibilityService::class.java.simpleName}"
        return enabled.split(':').any { entry ->
            entry.equals(fullName, ignoreCase = true) ||
                entry.equals(shortName, ignoreCase = true)
        }
    }

    @Synchronized
    fun isEffectivelyLocked(context: Context): Boolean {
        val p = prefs(context)
        val enabled = p.getBoolean(KEY_ENABLED, false)
        if (!enabled) return false
        val unlockAt = p.getLong(KEY_UNLOCK_AT, 0L)
        if (unlockAt > 0L && System.currentTimeMillis() >= unlockAt) {
            p.edit()
                .putBoolean(KEY_ENABLED, false)
                .putLong(KEY_UNLOCK_AT, 0L)
                .apply()
            return false
        }
        return true
    }

    fun isUnlockCountdownActive(context: Context): Boolean {
        if (!isEffectivelyLocked(context)) return false
        return prefs(context).getLong(KEY_UNLOCK_AT, 0L) > 0L
    }

    fun getCooldownMinutes(context: Context): Int =
        prefs(context).getInt(KEY_COOLDOWN_MINUTES, DEFAULT_COOLDOWN_MINUTES).coerceIn(1, 10080)

    fun getBlockSettings(context: Context): Boolean =
        prefs(context).getBoolean(KEY_BLOCK_SETTINGS, true)

    fun getBlockedPackages(context: Context): Set<String> {
        val raw = prefs(context).getStringSet(KEY_BLOCKED_PACKAGES, emptySet()) ?: emptySet()
        return raw
            .map { it.trim().lowercase(Locale.US) }
            .filter {
                it.isNotEmpty() &&
                    it != context.packageName.lowercase(Locale.US) &&
                    it !in PROTECTED_SYSTEM_PACKAGES
            }
            .toSet()
    }

    fun getBlockedEvents(context: Context): Int =
        prefs(context).getInt(KEY_BLOCKED_EVENTS, 0)

    fun incrementBlockedEvents(context: Context) {
        val p = prefs(context)
        val next = p.getInt(KEY_BLOCKED_EVENTS, 0) + 1
        p.edit().putInt(KEY_BLOCKED_EVENTS, next).apply()
    }

    fun getRemainingUnlockSeconds(context: Context): Long {
        if (!isEffectivelyLocked(context)) return 0L
        val unlockAt = prefs(context).getLong(KEY_UNLOCK_AT, 0L)
        if (unlockAt <= 0L) return 0L
        val diffMs = unlockAt - System.currentTimeMillis()
        return if (diffMs <= 0L) 0L else (diffMs + 999L) / 1000L
    }

    fun formatRemainingTurkish(context: Context): String {
        val total = getRemainingUnlockSeconds(context)
        if (total <= 0L) return ""
        val hours = total / 3600L
        val mins = (total % 3600L) / 60L
        val secs = total % 60L
        return when {
            hours > 0L -> if (mins > 0L) "$hours sa $mins dk" else "$hours saat"
            mins > 0L -> if (secs > 0L) "$mins dk $secs sn" else "$mins dk"
            else -> "$secs sn"
        }
    }

    @Synchronized
    fun setCooldownMinutes(context: Context, minutes: Int): Boolean {
        val safe = minutes.coerceIn(1, 10080)
        val current = getCooldownMinutes(context)
        if (isEffectivelyLocked(context) && safe < current) {
            return false
        }
        prefs(context).edit().putInt(KEY_COOLDOWN_MINUTES, safe).apply()
        return true
    }

    @Synchronized
    fun setBlockSettings(context: Context, block: Boolean): Boolean {
        if (isEffectivelyLocked(context) && !block) {
            return false
        }
        prefs(context).edit().putBoolean(KEY_BLOCK_SETTINGS, block).apply()
        return true
    }

    @Synchronized
    fun addBlockedPackage(context: Context, rawPkg: String): Boolean {
        val pkg = rawPkg.trim().lowercase(Locale.US)
        if (pkg.isEmpty() || !pkg.contains('.')) return false
        if (pkg == context.packageName.lowercase(Locale.US)) return false
        if (pkg in PROTECTED_SYSTEM_PACKAGES) return false

        val updated = getBlockedPackages(context).toMutableSet()
        if (!updated.add(pkg)) return false
        prefs(context).edit().putStringSet(KEY_BLOCKED_PACKAGES, updated).apply()
        return true
    }

    @Synchronized
    fun removeBlockedPackage(context: Context, rawPkg: String): Boolean {
        if (isEffectivelyLocked(context)) return false
        val pkg = rawPkg.trim().lowercase(Locale.US)
        val updated = getBlockedPackages(context).toMutableSet()
        if (!updated.remove(pkg)) return false
        prefs(context).edit().putStringSet(KEY_BLOCKED_PACKAGES, updated).apply()
        return true
    }

    @Synchronized
    fun enableStrictMode(context: Context): Boolean {
        if (!isDeviceAdminActive(context) && !isAccessibilityEnabled(context)) {
            return false
        }
        prefs(context).edit()
            .putBoolean(KEY_ENABLED, true)
            .putLong(KEY_UNLOCK_AT, 0L)
            .apply()
        return true
    }

    @Synchronized
    fun requestUnlock(context: Context): Boolean {
        if (!isEffectivelyLocked(context)) return false
        val p = prefs(context)
        if (p.getLong(KEY_UNLOCK_AT, 0L) > 0L) return true
        val unlockAt = System.currentTimeMillis() + getCooldownMinutes(context) * 60_000L
        p.edit().putLong(KEY_UNLOCK_AT, unlockAt).apply()
        return true
    }

    @Synchronized
    fun cancelUnlock(context: Context): Boolean {
        if (!isEffectivelyLocked(context)) return false
        prefs(context).edit().putLong(KEY_UNLOCK_AT, 0L).apply()
        return true
    }

    @Synchronized
    fun removeDeviceAdmin(context: Context): Boolean {
        if (isEffectivelyLocked(context)) return false
        val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
            ?: return false
        val component = adminComponent(context)
        if (!dpm.isAdminActive(component)) return true
        return try {
            dpm.removeActiveAdmin(component)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun getStatusMap(context: Context): Map<String, Any> {
        val locked = isEffectivelyLocked(context)
        val p = prefs(context)
        val unlockAt = if (locked) p.getLong(KEY_UNLOCK_AT, 0L) else 0L
        val remainingSec = getRemainingUnlockSeconds(context)
        return mapOf(
            "enabled" to locked,
            "cooldownMinutes" to getCooldownMinutes(context),
            "unlockAtMillis" to unlockAt,
            "remainingUnlockSeconds" to remainingSec,
            "blockSettings" to getBlockSettings(context),
            "blockedPackages" to getBlockedPackages(context).sorted(),
            "blockedEvents" to getBlockedEvents(context),
            "deviceAdminActive" to isDeviceAdminActive(context),
            "accessibilityActive" to isAccessibilityEnabled(context)
        )
    }

    fun getInstalledApps(context: Context): List<Map<String, String>> {
        val pm = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolved = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.queryIntentActivities(
                    intent,
                    PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_ALL.toLong())
                )
            } else {
                @Suppress("DEPRECATION")
                pm.queryIntentActivities(intent, PackageManager.MATCH_ALL)
            }
        } catch (_: Exception) {
            emptyList()
        }

        val selfPkg = context.packageName.lowercase(Locale.US)
        val byPackage = LinkedHashMap<String, String>()
        for (info in resolved) {
            val pkg = info.activityInfo?.packageName?.trim() ?: continue
            val lower = pkg.lowercase(Locale.US)
            if (lower == selfPkg || lower in PROTECTED_SYSTEM_PACKAGES) continue
            if (byPackage.containsKey(lower)) continue
            val label = try {
                info.loadLabel(pm)?.toString()?.trim().orEmpty()
            } catch (_: Exception) {
                ""
            }
            byPackage[lower] = if (label.isNotEmpty()) label else pkg
        }

        return byPackage.entries
            .sortedBy { it.value.lowercase(Locale.forLanguageTag("tr")) }
            .map { mapOf("package" to it.key, "name" to it.value) }
    }
}
