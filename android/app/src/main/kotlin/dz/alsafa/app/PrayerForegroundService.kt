package dz.alsafa.app

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

class PrayerForegroundService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val update = object : Runnable {
        override fun run() {
            Notifications.refreshPersistent(this@PrayerForegroundService)
            handler.postDelayed(this, nextDelay())
        }
    }

    private fun nextDelay(): Long {
        val now = System.currentTimeMillis()
        val w = Notifications.WINDOW
        val time = Store.next(this, now - w)?.time ?: return 60_000L
        val change = listOf(time - w, time, time + w).firstOrNull { it > now } ?: return 60_000L
        return (change - now + 500L).coerceAtMost(60_000L)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
        } else {
            0
        }
        ServiceCompat.startForeground(
            this, Notifications.PERSISTENT_ID, Notifications.persistent(this), type,
        )
        handler.removeCallbacks(update)
        handler.postDelayed(update, nextDelay())
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(update)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        /** يشغّل الخدمة أو يوقفها حسب الإعداد المحفوظ. */
        fun apply(context: Context) {
            val intent = Intent(context, PrayerForegroundService::class.java)
            if (!Store.persistent(context)) {
                context.stopService(intent)
                return
            }
            try {
                ContextCompat.startForegroundService(context, intent)
            } catch (_: IllegalStateException) {
                // منع النظام التشغيل من الخلفية: نكتفي بتحديث الإشعار.
                Notifications.refreshPersistent(context)
            }
        }
    }
}
