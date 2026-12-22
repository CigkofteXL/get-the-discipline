package com.example.get_the_discipline

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.SystemClock

class GtdGuardService : Service() {

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopGuard()
                stopSelf()
                return START_NOT_STICKY
            }
            else -> {
                if (!StrictModeManager.isEffectivelyLocked(this)) {
                    stopGuard()
                    stopSelf()
                    return START_NOT_STICKY
                }
                startForegroundNotification()
                isRunning = true
                return START_STICKY
            }
        }
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        if (StrictModeManager.isEffectivelyLocked(this) || GtdVpnService.shouldRun(this)) {
            scheduleRestore(this, 1000L)
        }
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        isRunning = false
        super.onDestroy()
    }

    private fun stopGuard() {
        isRunning = false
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
                NativeL10n.t(this, "Katı Mod Koruması", "Strict Mode Guard"),
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = NativeL10n.t(
                    this@GtdGuardService,
                    "Katı Mod aktifken koruma servisini arka planda ayakta tutar",
                    "Keeps Strict Mode protection alive in the background"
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
            2002,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val blockedCount = StrictModeManager.getBlockedPackages(this).size
        val contentText = if (blockedCount > 0) {
            NativeL10n.t(
                this,
                "Katı Mod aktif ($blockedCount uygulama kilitli)",
                "Strict Mode active ($blockedCount apps locked)"
            )
        } else {
            NativeL10n.t(
                this,
                "Katı Mod koruması arka planda aktif",
                "Strict Mode protection active in background"
            )
        }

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
            isRunning = false
            stopSelf()
        }
    }

    companion object {
        const val ACTION_START = "com.example.get_the_discipline.GUARD_START"
        const val ACTION_STOP = "com.example.get_the_discipline.GUARD_STOP"
        const val ACTION_REFRESH = "com.example.get_the_discipline.GUARD_REFRESH"

        private const val CHANNEL_ID = "gtd_guard"
        private const val NOTIFICATION_ID = 2002
        private const val RESTORE_REQ_CODE = 2099

        @Volatile
        var isRunning: Boolean = false
            private set

        fun sync(context: Context) {
            val appCtx = context.applicationContext
            if (StrictModeManager.isEffectivelyLocked(appCtx)) {
                val intent = Intent(appCtx, GtdGuardService::class.java).apply {
                    action = if (isRunning) ACTION_REFRESH else ACTION_START
                }
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        appCtx.startForegroundService(intent)
                    } else {
                        appCtx.startService(intent)
                    }
                } catch (_: Exception) {
                }
            } else if (isRunning) {
                val intent = Intent(appCtx, GtdGuardService::class.java).apply {
                    action = ACTION_STOP
                }
                try {
                    appCtx.startService(intent)
                } catch (_: Exception) {
                }
            }
        }

        fun scheduleRestore(context: Context, delayMs: Long = 1000L) {
            val appCtx = context.applicationContext
            val alarmManager = appCtx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return
            val intent = Intent(appCtx, ReminderReceiver::class.java).apply {
                action = ReminderReceiver.ACTION_RESTORE_PROTECTION
            }
            val pending = PendingIntent.getBroadcast(
                appCtx,
                RESTORE_REQ_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val triggerAt = SystemClock.elapsedRealtime() + delayMs
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.ELAPSED_REALTIME_WAKEUP,
                        triggerAt,
                        pending
                    )
                } else {
                    alarmManager.set(
                        AlarmManager.ELAPSED_REALTIME_WAKEUP,
                        triggerAt,
                        pending
                    )
                }
            } catch (_: Exception) {
            }
        }
    }
}
