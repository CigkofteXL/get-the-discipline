package com.example.get_the_discipline

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ReminderScheduler.ACTION_SHOW_REMINDER -> {
                val id = intent.getIntExtra(ReminderScheduler.EXTRA_ID, -1)
                if (id <= 0) return
                if (!ReminderScheduler.isReminderEnabled(context, id)) return

                val title = intent.getStringExtra(ReminderScheduler.EXTRA_TITLE)
                    ?: "Get The Discipline"
                val body = intent.getStringExtra(ReminderScheduler.EXTRA_BODY)
                    ?: NativeL10n.t(
                        context,
                        "Günlük kontrolünü unutma.",
                        "Don't forget your daily check-in."
                    )
                val hour = intent.getIntExtra(ReminderScheduler.EXTRA_HOUR, 21)
                val minute = intent.getIntExtra(ReminderScheduler.EXTRA_MINUTE, 0)

                ReminderScheduler.showNotification(context, id, title, body)
                ReminderScheduler.scheduleSingle(
                    context = context,
                    id = id,
                    title = title,
                    body = body,
                    hour = hour,
                    minute = minute,
                    forceTomorrow = true
                )
            }
            ReminderScheduler.ACTION_FOCUS_DONE -> {
                val mins = intent.getIntExtra(ReminderScheduler.EXTRA_FOCUS_MINUTES, 25)
                ReminderScheduler.showNotification(
                    context = context,
                    id = 1998,
                    title = NativeL10n.t(context, "Odak tamamlandı", "Focus complete"),
                    body = NativeL10n.t(
                        context,
                        "$mins dakikalık odak bloğunu tamamladın.",
                        "You completed your $mins-minute focus block."
                    )
                )
            }
            ACTION_RESTORE_PROTECTION -> {
                restoreProtection(context)
            }
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> {
                ReminderScheduler.rescheduleAll(context)
                restoreProtection(context)
            }
        }
    }

    private fun restoreProtection(context: Context) {
        if (StrictModeManager.isEffectivelyLocked(context)) {
            GtdGuardService.sync(context)
        }
        if (GtdVpnService.shouldRun(context) && !GtdVpnService.isRunning) {
            GtdVpnService.startIfPrepared(context)
        }
    }

    companion object {
        const val ACTION_RESTORE_PROTECTION = "com.example.get_the_discipline.RESTORE_PROTECTION"
    }
}
