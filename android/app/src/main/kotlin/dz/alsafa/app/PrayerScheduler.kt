package dz.alsafa.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

/** يجدول منبهاً واحداً للصلاة القادمة، وعند إطلاقه يُجدول التالي. */
object PrayerScheduler {
    private const val REQUEST_CODE = 100

    /** منبه مدن العالم: رمز طلب مستقل حتى لا يمس أذان المدينة الأساسية. */
    private fun scheduleCity(context: Context) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val last = Store.prefs(context).getLong("city_last_fired", 0L)
        val now = System.currentTimeMillis()
        val after = if (last in now..now + 60_000L) last else now
        val next = Store.alarms(context, "city_alarms").firstOrNull { it.time > after }
        val intent = Intent(context, PrayerAlarmReceiver::class.java)
        if (next != null) {
            intent.putExtra("name", next.name).putExtra("time", next.time).putExtra("adhan", next.adhan)
        }
        val pending = PendingIntent.getBroadcast(
            context, 101, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        if (next == null) {
            manager.cancel(pending)
        } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()) {
            manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.time, pending)
        } else {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.time, pending)
        }
    }

    fun scheduleNext(context: Context) {
        scheduleCity(context)
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        // الرمز نفسه دائماً، فيستبدل المنبه الجديد المنبه القديم.
        val intent = Intent(context, PrayerAlarmReceiver::class.java)
        val last = Store.prefs(context).getLong("last_fired", 0L)
        val now = System.currentTimeMillis()
        // لا نعيد المنبه الذي أُطلق للتو (قد يصل أبكر بقليل من وقته).
        val after = if (last in now..now + 60_000L) last else now
        val next = Store.next(context, after)
        if (next != null) {
            intent.putExtra("name", next.name)
            intent.putExtra("time", next.time)
            intent.putExtra("adhan", next.adhan)
        }
        val pending = PendingIntent.getBroadcast(
            context, REQUEST_CODE, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        if (next == null) {
            manager.cancel(pending)
            return
        }
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()
        if (exact) {
            manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.time, pending)
        } else {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.time, pending)
        }
    }
}
