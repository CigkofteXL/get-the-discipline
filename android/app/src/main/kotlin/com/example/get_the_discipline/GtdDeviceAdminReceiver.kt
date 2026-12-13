package com.example.get_the_discipline

import android.app.admin.DeviceAdminReceiver
import android.content.Context
import android.content.Intent

class GtdDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onDisableRequested(context: Context, intent: Intent): CharSequence {
        if (!StrictModeManager.isEffectivelyLocked(context)) {
            return "Kaldırma koruması devre dışı bırakılacak."
        }
        val remaining = StrictModeManager.formatRemainingTurkish(context)
        return if (remaining.isNotEmpty()) {
            "Katı Mod soğuma süresi devam ediyor ($remaining kaldı). " +
                "Dürtü geçene kadar bekle."
        } else {
            "Katı Mod şu an aktif. Kapatmak için önce Get The Discipline " +
                "içinden soğuma süresini başlatmalısın."
        }
    }
}
