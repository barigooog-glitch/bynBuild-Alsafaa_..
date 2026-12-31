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
        val city = name.contains('|')
        val key = if (city) "city_last_fired" else "last_fired"
        // تنبيه مدينة متأخر لا فائدة منه.
        if (time != prefs.getLong(key, 0L) && !(city && late >= 15 * 60_000L)) {
            prefs.edit().putLong(key, time).apply()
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
