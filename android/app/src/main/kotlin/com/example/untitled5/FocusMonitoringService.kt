package com.example.untitled5

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Foreground service that keeps the app's existing process (and its
 * already-running Flutter engine/isolate — the one the user opened) alive
 * and prioritized while a focus session is active, screen off or app
 * backgrounded.
 *
 * Deliberately does **not** spin up a second, headless Flutter engine.
 * All session/detection logic (PhysicalStateDetector, FocusSessionCubit,
 * violation/alarm handling) keeps running in the one Dart isolate that was
 * already executing when the session started — this service's only job is
 * to stop Android from killing that process. The alternative (a headless
 * engine dedicated to background work, the pattern used by apps that must
 * do something *without ever being opened*) would duplicate the entire
 * detection algorithm in Kotlin, which FocusGuard has no need for: a
 * session can only ever be *started* from the running app.
 *
 * Known limitation, stated honestly rather than papered over (spec §31):
 * a foreground service + wake lock is the standard, well-established
 * mitigation against Android's background execution limits, but it is not
 * an absolute guarantee — aggressive OEM battery managers (some Xiaomi,
 * OnePlus, Samsung builds) or extreme memory pressure can still kill the
 * process. If that happens, the session state is lost — there is no
 * process-restart recovery in this design, matching the simplicity
 * trade-off above. `START_NOT_STICKY` reflects this honestly: restarting
 * an empty service with no session state to resume would be meaningless.
 */
class FocusMonitoringService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
        acquireWakeLock()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun acquireWakeLock() {
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "$packageName:focusMonitoring",
        ).apply {
            setReferenceCounted(false)
            acquire(MAX_WAKE_LOCK_DURATION_MS)
        }
    }

    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Focus session monitoring",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Shown while a focus session is actively being monitored."
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val contentIntent = launchIntent?.let {
            PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Focus session active")
            .setContentText("FocusGuard is monitoring your phone. Tap to return.")
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setOngoing(true)
            .setContentIntent(contentIntent)
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "focusguard_monitoring"
        private const val NOTIFICATION_ID = 1001

        // Safety cap matching the service's own honest limits — a wake
        // lock is not meant to be held forever regardless of Dart-side
        // state; the Dart side re-acquires implicitly by keeping the
        // service alive (stop() + start() is not called mid-session, so
        // this only matters if a session vastly outlives this duration).
        private const val MAX_WAKE_LOCK_DURATION_MS = 6 * 60 * 60 * 1000L // 6 hours

        fun start(context: Context) {
            val intent = Intent(context, FocusMonitoringService::class.java)
            ContextCompat.startForegroundService(context, intent)
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, FocusMonitoringService::class.java))
        }
    }
}
