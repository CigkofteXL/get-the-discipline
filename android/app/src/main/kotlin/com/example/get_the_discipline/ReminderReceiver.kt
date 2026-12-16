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
                    ?: "Günlük kontrolünü unutma."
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
                val id = intent.getIntExtra(ReminderScheduler.EXTRA_ID, 1998)
                val title = intent.getStringExtra(ReminderScheduler.EXTRA_TITLE)
                    ?: "Odak süresi tamamlandı"
                val body = intent.getStringExtra(ReminderScheduler.EXTRA_BODY)
                    ?: "Tebrikler, odak bloğunu bitirdin."
                ReminderScheduler.showNotification(context, id, title, body)
            }
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> {
                ReminderScheduler.rescheduleAll(context)
            }
        }
    }
}
