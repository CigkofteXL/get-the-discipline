package com.example.get_the_discipline

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

object ReminderScheduler {
    const val ACTION_SHOW_REMINDER = "com.example.get_the_discipline.SHOW_REMINDER"
    const val ACTION_FOCUS_DONE = "com.example.get_the_discipline.FOCUS_DONE"
    const val EXTRA_ID = "reminder_id"
    const val EXTRA_TITLE = "reminder_title"
    const val EXTRA_BODY = "reminder_body"
    const val EXTRA_HOUR = "reminder_hour"
    const val EXTRA_MINUTE = "reminder_minute"
    const val EXTRA_FOCUS_MINUTES = "focus_minutes"

    private const val FOCUS_NOTIFICATION_ID = 1998
    private const val PREFS_NAME = "gtd_native_prefs"
    private const val KEY_REMINDERS_JSON = "reminders_json"
    private const val CHANNEL_ID = "gtd_reminders"

    fun syncReminders(context: Context, remindersJson: String) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val oldJson = prefs.getString(KEY_REMINDERS_JSON, "[]") ?: "[]"
        cancelFromJson(context, oldJson)

        prefs.edit().putString(KEY_REMINDERS_JSON, remindersJson).apply()
        scheduleFromJson(context, remindersJson)
    }

    fun rescheduleAll(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val saved = prefs.getString(KEY_REMINDERS_JSON, "[]") ?: "[]"
        scheduleFromJson(context, saved)
    }

    fun scheduleFocusNotification(context: Context, delaySeconds: Int, minutes: Int) {
        val safeDelay = delaySeconds.coerceAtLeast(1)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            action = ACTION_FOCUS_DONE
            putExtra(EXTRA_FOCUS_MINUTES, minutes.coerceAtLeast(1))
        }
        val pending = PendingIntent.getBroadcast(
            context,
            FOCUS_NOTIFICATION_ID,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val triggerAt = System.currentTimeMillis() + safeDelay * 1000L
        scheduleAlarmAt(alarmManager, triggerAt, pending)
    }

    fun cancelFocusNotification(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            action = ACTION_FOCUS_DONE
        }
        val pending = PendingIntent.getBroadcast(
            context,
            FOCUS_NOTIFICATION_ID,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pending)
    }

    private fun scheduleAlarmAt(
        alarmManager: AlarmManager,
        triggerAt: Long,
        pending: PendingIntent
    ) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                } else {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, pending)
            }
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, pending)
            }
        }
    }

    private fun cancelFromJson(context: Context, jsonStr: String) {
        try {
            val arr = JSONArray(jsonStr)
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val id = obj.optInt("id", -1)
                if (id > 0) cancelSingle(context, id)
            }
        } catch (_: Exception) {
        }
    }

    private fun scheduleFromJson(context: Context, jsonStr: String) {
        try {
            val arr = JSONArray(jsonStr)
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val id = obj.optInt("id", -1)
                if (id <= 0) continue
                val enabled = obj.optBoolean("enabled", false)
                if (!enabled) {
                    cancelSingle(context, id)
                    continue
                }
                val title = obj.optString("title", "Get The Discipline")
                val fallbackBody = NativeL10n.t(
                    context,
                    "Günlük kontrolünü unutma.",
                    "Don't forget your daily check-in."
                )
                val body = obj.optString("body", fallbackBody)
                val hour = obj.optInt("hour", 21).coerceIn(0, 23)
                val minute = obj.optInt("minute", 0).coerceIn(0, 59)
                scheduleSingle(context, id, title, body, hour, minute, forceTomorrow = false)
            }
        } catch (_: Exception) {
        }
    }

    fun isReminderEnabled(context: Context, id: Int): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val saved = prefs.getString(KEY_REMINDERS_JSON, "[]") ?: "[]"
        return try {
            val arr = JSONArray(saved)
            for (i in 0 until arr.length()) {
                val obj: JSONObject = arr.optJSONObject(i) ?: continue
                if (obj.optInt("id", -1) == id) {
                    return obj.optBoolean("enabled", false)
                }
            }
            false
        } catch (_: Exception) {
            false
        }
    }

    fun scheduleSingle(
        context: Context,
        id: Int,
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        forceTomorrow: Boolean
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            action = ACTION_SHOW_REMINDER
            putExtra(EXTRA_ID, id)
            putExtra(EXTRA_TITLE, title)
            putExtra(EXTRA_BODY, body)
            putExtra(EXTRA_HOUR, hour)
            putExtra(EXTRA_MINUTE, minute)
        }
        val pending = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (forceTomorrow || timeInMillis <= System.currentTimeMillis() + 5000L) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }

        scheduleAlarmAt(alarmManager, cal.timeInMillis, pending)
    }

    fun cancelSingle(context: Context, id: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            action = ACTION_SHOW_REMINDER
        }
        val pending = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pending)
    }

    fun hasNotificationPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    }

    fun showNotification(context: Context, id: Int, title: String, body: String): Boolean {
        if (!hasNotificationPermission(context)) return false
        val manager = context.getSystemService(NotificationManager::class.java) ?: return false

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                NativeL10n.t(context, "Hatırlatıcılar", "Reminders"),
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = NativeL10n.t(
                    context,
                    "Sabah, riskli saat, akşam ve odak bitiş bildirimleri",
                    "Morning, high-risk hour, evening, and focus completion notifications"
                )
            }
            manager.createNotificationChannel(channel)
        }

        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPending = PendingIntent.getActivity(
            context,
            id,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        val notification = builder
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setSmallIcon(R.mipmap.ic_launcher)
            .setAutoCancel(true)
            .setContentIntent(openPending)
            .build()

        manager.notify(id, notification)
        return true
    }
}
