package dz.alsafa.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object Notifications {
    const val PERSISTENT_ID = 7101
    const val TEST_ID = 7102
    const val ADHAN_ID = 7103
    const val PRAYER_ID = 7104

    const val PERSISTENT = "alsafa_persistent"
    const val ADHAN = "alsafa_adhan_playback"
    const val PRAYER_SOUND = "alsafa_prayer_adhan"
    const val PRAYER_SILENT = "alsafa_prayer_silent"
    private const val TEST = "alsafa_test"

    fun manager(context: Context) =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    fun createChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        fun channel(id: String, name: String, importance: Int, mute: Boolean) {
            val channel = NotificationChannel(id, name, importance)
            if (mute) channel.setSound(null, null)
            manager(context).createNotificationChannel(channel)
        }
        channel(PERSISTENT, "الإشعار الدائم", NotificationManager.IMPORTANCE_LOW, true)
        // صوت الأذان يشغّله AdhanService، لذا القناة نفسها صامتة.
        channel(ADHAN, "الأذان", NotificationManager.IMPORTANCE_HIGH, true)
        manager(context).deleteNotificationChannel("alsafa_prayer_sound")
        val adhan = NotificationChannel(PRAYER_SOUND, "تنبيهات الصلاة بالأذان", NotificationManager.IMPORTANCE_HIGH)
        adhan.setSound(
            android.net.Uri.parse("android.resource://${context.packageName}/raw/adhan_1"),
            android.media.AudioAttributes.Builder()
                .setUsage(android.media.AudioAttributes.USAGE_ALARM).build(),
        )
        manager(context).createNotificationChannel(adhan)
        channel(PRAYER_SILENT, "تنبيهات الصلاة الصامتة", NotificationManager.IMPORTANCE_DEFAULT, true)
        channel(TEST, "اختبار الصفى", NotificationManager.IMPORTANCE_DEFAULT, true)
    }

    fun openApp(context: Context): PendingIntent = PendingIntent.getActivity(
        context, 0, Intent(context, MainActivity::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun builder(context: Context, channel: String): NotificationCompat.Builder =
        NotificationCompat.Builder(context, channel)
            .setSmallIcon(R.drawable.ic_stat_prayer)
            .setContentIntent(openApp(context))

    fun persistent(context: Context): Notification {
        createChannels(context)
        val next = Store.next(context, System.currentTimeMillis())
        val dismissed = PendingIntent.getBroadcast(
            context, 1,
            Intent(context, BootReceiver::class.java).setAction(BootReceiver.ACTION_RESTORE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = builder(context, PERSISTENT)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setDeleteIntent(dismissed)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
        if (next == null) {
            builder.setContentTitle("الصفى الإسلامي").setContentText("افتح التطبيق لتحديث المواقيت")
        } else {
            val clock = SimpleDateFormat("HH:mm", Locale.US).format(Date(next.time))
            builder.setContentTitle("الصلاة القادمة: ${next.name}")
                .setContentText("على الساعة $clock")
                .setWhen(next.time)
                .setShowWhen(true)
                .setUsesChronometer(true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) builder.setChronometerCountDown(true)
            // أحمر في آخر 30 دقيقة (يتحدث كل دقيقة).
            if (next.time - System.currentTimeMillis() <= 30 * 60_000L) {
                builder.setColor(0xFFD32F2F.toInt()).setColorized(true)
            }
        }
        return builder.build()
    }

    fun refreshPersistent(context: Context) {
        if (Store.persistent(context)) manager(context).notify(PERSISTENT_ID, persistent(context))
    }

    fun prayer(context: Context, name: String, silent: Boolean) {
        createChannels(context)
        val channel = if (silent) PRAYER_SILENT else PRAYER_SOUND
        manager(context).notify(
            PRAYER_ID,
            builder(context, channel)
                .setContentTitle("حان الآن وقت صلاة $name")
                .setContentText("الصفى الإسلامي")
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
                .build(),
        )
    }

    fun test(context: Context) {
        createChannels(context)
        manager(context).notify(
            TEST_ID,
            builder(context, TEST)
                .setContentTitle("الصفى الإسلامي")
                .setContentText("هذا إشعار اختباري")
                .setAutoCancel(true)
                .build(),
        )
    }
}
