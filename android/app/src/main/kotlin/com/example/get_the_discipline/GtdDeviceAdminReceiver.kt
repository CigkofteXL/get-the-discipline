package com.example.get_the_discipline

import android.app.admin.DeviceAdminReceiver
import android.content.Context
import android.content.Intent

class GtdDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onDisableRequested(context: Context, intent: Intent): CharSequence {
        if (!StrictModeManager.isEffectivelyLocked(context)) {
            return NativeL10n.t(
                context,
                "Kaldırma koruması devre dışı bırakılacak.",
                "Uninstall protection will be disabled."
            )
        }
        val remaining = StrictModeManager.formatRemaining(context)
        return if (remaining.isNotEmpty()) {
            NativeL10n.t(
                context,
                "Katı Mod soğuma süresi devam ediyor ($remaining kaldı). Dürtü geçene kadar bekle.",
                "Strict Mode cooldown is in progress ($remaining left). Wait until the urge passes."
            )
        } else {
            NativeL10n.t(
                context,
                "Katı Mod şu an aktif. Kapatmak için önce Get The Discipline içinden soğuma süresini başlatmalısın.",
                "Strict Mode is currently active. Start the unlock cooldown inside Get The Discipline first."
            )
        }
    }
}
