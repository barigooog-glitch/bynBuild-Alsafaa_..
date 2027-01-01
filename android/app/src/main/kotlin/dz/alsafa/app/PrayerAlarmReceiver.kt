package dz.alsafa.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PrayerAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val name = intent.getStringExtra("name") ?: return
        // منبه مدينة باقٍ من 1.43.0 (صيغته "الصلاة|المدينة"): لا أذان له.
        if (name.contains('|')) {
            PrayerScheduler.scheduleNext(context)
            return
        }
        val time = intent.getLongExtra("time", 0L)
        val prefs = Store.prefs(context)
        val late = System.currentTimeMillis() - time
        if (time != prefs.getLong("last_fired", 0L)) {
            prefs.edit().putLong("last_fired", time).apply()
            // لا نؤذّن ولا نهزّ إذا تأخر المنبه كثيراً (الهاتف كان مغلقاً مثلاً).
            val onTime = late < 15 * 60_000L
            // الاهتزاز مستقل عن صوت الأذان: يعمل حتى لو أُوقف الصوت لهذه الصلاة.
            if (onTime && AdhanVibration.enabled(context)) AdhanVibration.play(context)
            if (onTime && intent.getBooleanExtra("adhan", true)) {
                try {
                    AdhanService.play(context, name)
                } catch (_: IllegalStateException) {
                    // بدون إذن المنبه الدقيق قد يمنع النظام الخدمة.
                    Notifications.prayer(context, name, false)
                }
            } else {
                Notifications.prayer(context, name, true)
            }
        }
        PrayerScheduler.scheduleNext(context)
        Notifications.refreshPersistent(context)
    }
}
