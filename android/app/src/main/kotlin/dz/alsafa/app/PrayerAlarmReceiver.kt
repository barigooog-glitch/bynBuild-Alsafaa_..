package dz.alsafa.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PrayerAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val name = intent.getStringExtra("name") ?: return
        val time = intent.getLongExtra("time", 0L)
        val prefs = Store.prefs(context)
        val late = System.currentTimeMillis() - time
        if (time != prefs.getLong("last_fired", 0L)) {
            prefs.edit().putLong("last_fired", time).apply()
            val silent = prefs.getBoolean("silent", true)
            // لا نؤذّن إذا تأخر المنبه كثيراً (الهاتف كان مغلقاً مثلاً).
            if (late < 15 * 60_000L && intent.getBooleanExtra("adhan", true)) {
                try {
                    AdhanService.play(context, name)
                } catch (_: IllegalStateException) {
                    // بدون إذن المنبه الدقيق قد يمنع النظام الخدمة.
                    Notifications.prayer(context, name, false)
                }
            } else {
                Notifications.prayer(context, name, silent)
            }
        }
        PrayerScheduler.scheduleNext(context)
        Notifications.refreshPersistent(context)
    }
}
