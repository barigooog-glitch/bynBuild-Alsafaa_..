package dz.alsafa.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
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
        channel(PERSISTENT, Store.t(context, "الإشعار الدائم", "Persistent notification", "Notification permanente", "Kalıcı bildirim", "Notificación permanente", "常駐通知"), NotificationManager.IMPORTANCE_LOW, true)
        // صوت الأذان يشغّله AdhanService، لذا القناة نفسها صامتة.
        channel(ADHAN, Store.t(context, "الأذان", "Adhan", "Adhan", "Ezan", "Adhan", "アザーン"), NotificationManager.IMPORTANCE_HIGH, true)
        manager(context).deleteNotificationChannel("alsafa_prayer_sound")
        val adhan = NotificationChannel(PRAYER_SOUND, Store.t(context, "تنبيهات الصلاة بالأذان", "Prayer alerts with adhan", "Alertes avec adhan", "Ezanlı namaz uyarıları", "Avisos de oración con adhan", "アザーン付き礼拝通知"), NotificationManager.IMPORTANCE_HIGH)
        adhan.setSound(
            android.net.Uri.parse("android.resource://${context.packageName}/raw/adhan_1"),
            android.media.AudioAttributes.Builder()
                .setUsage(android.media.AudioAttributes.USAGE_ALARM).build(),
        )
        manager(context).createNotificationChannel(adhan)
        channel(PRAYER_SILENT, Store.t(context, "تنبيهات الصلاة الصامتة", "Silent prayer alerts", "Alertes silencieuses", "Sessiz namaz uyarıları", "Avisos de oración silenciosos", "無音の礼拝通知"), NotificationManager.IMPORTANCE_DEFAULT, true)
        channel(TEST, Store.t(context, "اختبار AL SAFA", "AL SAFA test", "Test AL SAFA", "AL SAFA testi", "Prueba de AL SAFA", "AL SAFAテスト"), NotificationManager.IMPORTANCE_DEFAULT, true)
    }

    fun openApp(context: Context): PendingIntent = PendingIntent.getActivity(
        context, 0, Intent(context, MainActivity::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    const val ACTION_LOCATE = "dz.alsafa.app.LOCATE"

    private fun updateLocation(context: Context): PendingIntent = PendingIntent.getActivity(
        context, 2,
        Intent(context, MainActivity::class.java).setAction(ACTION_LOCATE)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    const val ACTION_UPDATE = "dz.alsafa.app.UPDATE"

    /** الضغط على إشعار التحديث يفتح نافذة التحديث مباشرة. */
    fun openUpdate(context: Context): PendingIntent = PendingIntent.getActivity(
        context, 3,
        Intent(context, MainActivity::class.java).setAction(ACTION_UPDATE)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun builder(context: Context, channel: String): NotificationCompat.Builder =
        NotificationCompat.Builder(context, channel)
            .setSmallIcon(R.drawable.ic_stat_prayer)
            .setContentIntent(openApp(context))

    /** مدة اللون الأحمر قبل الصلاة وبعدها. */
    const val WINDOW = 20 * 60_000L

    fun persistent(context: Context): Notification {
        createChannels(context)
        val now = System.currentTimeMillis()
        // عدّ تصاعدي منذ الصلاة السابقة حتى منتصف المدة، ثم تنازلي للقادمة.
        val previous = Store.previous(context, now)
        val next = Store.next(context, now)
        val shown = if (previous != null &&
            (next == null || now - previous.time < (next.time - previous.time) / 2)
        ) previous else next
        val dismissed = PendingIntent.getBroadcast(
            context, 1,
            Intent(context, BootReceiver::class.java).setAction(BootReceiver.ACTION_RESTORE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = builder(context, PERSISTENT)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(true)
            .setDeleteIntent(dismissed)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
        if (shown == null) {
            return builder.setContentTitle("AL SAFA")
                .setContentText(Store.t(context, "افتح التطبيق لتحديث المواقيت", "Open the app to update times", "Ouvrez l’application pour actualiser", "Vakitleri güncellemek için uygulamayı açın", "Abre la app para actualizar los horarios", "アプリを開いて時刻を更新してください")).build()
        }
        val date = Date(shown.time)
        val half = java.util.Calendar.getInstance().apply { time = date }.get(java.util.Calendar.AM_PM)
        val clock = SimpleDateFormat("hh:mm", Locale.US).format(date) +
            if (half == java.util.Calendar.AM) Store.t(context, " ص", " AM", " AM", " ÖÖ", " AM", " AM") else Store.t(context, " م", " PM", " PM", " ÖS", " PM", " PM")
        val header = listOf(Store.hijri(context, now), Store.prefs(context).getString("city", "") ?: "")
            .filter { it.isNotEmpty() }.joinToString("  |  ")
        val after = shown.time <= now
        val red = kotlin.math.abs(shown.time - now) <= WINDOW
        val id = if (red) R.id.red else R.id.normal
        val views = RemoteViews(context.packageName, R.layout.notification_prayer)
        views.setTextViewText(R.id.header, header)
        views.setTextViewText(R.id.prayer, "${Store.prayerName(context, shown.name)}, $clock")
        views.setViewVisibility(R.id.red, if (red) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.normal, if (red) View.GONE else View.VISIBLE)
        views.setChronometer(
            id, SystemClock.elapsedRealtime() + shown.time - now, if (after) "+ %s" else "- %s", true,
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) views.setChronometerCountDown(id, !after)
        return builder.setContentTitle(header).setContentText("${Store.prayerName(context, shown.name)}, $clock")
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setCustomContentView(views)
            .setCustomBigContentView(views)
            .addAction(0, Store.t(context, "افتح AL SAFA", "Open AL SAFA", "Ouvrir AL SAFA", "AL SAFA’yı aç", "Abrir AL SAFA", "AL SAFAを開く"), openApp(context))
            .addAction(0, Store.t(context, "تحديث الموقع", "Update location", "Actualiser la position", "Konumu güncelle", "Actualizar ubicación", "現在地を更新"), updateLocation(context))
            .build()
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
                .setContentTitle(Store.prayerTitle(context, name))
                .setContentText("AL SAFA")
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
                .setContentTitle("AL SAFA")
                .setContentText(Store.t(context, "هذا إشعار اختباري", "This is a test notification", "Ceci est une notification de test", "Bu bir deneme bildirimidir", "Esta es una notificación de prueba", "これはテスト通知です"))
                .setAutoCancel(true)
                .build(),
        )
    }
}
