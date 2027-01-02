package dz.alsafa.app

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

/** يشغّل الأذان كاملاً في خدمة أمامية، مع زر إيقاف. */
class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private val handler = Handler(Looper.getMainLooper())
    private val timeout = Runnable { stopSelf() }
    // مكالمة واردة أو تطبيق آخر يأخذ الصوت: يتوقف الأذان. الإشعارات القصيرة لا توقفه.
    private val focus = AudioManager.OnAudioFocusChangeListener { change ->
        if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) stopSelf()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || intent.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        val name = intent.getStringExtra("name") ?: "الصلاة"
        Notifications.createChannels(this)
        val stop = android.app.PendingIntent.getService(
            this, 2, Intent(this, AdhanService::class.java).setAction(ACTION_STOP),
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = Notifications.builder(this, Notifications.ADHAN)
            .setContentTitle(Store.prayerTitle(this, name))
            .setContentText("AL SAFA")
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setDeleteIntent(stop)
            .addAction(android.R.drawable.ic_media_pause, Store.t(this, "إيقاف", "Stop", "Arrêter", "Durdur", "Detener", "停止"), stop)
            .build()
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
        } else {
            0
        }
        ServiceCompat.startForeground(this, Notifications.ADHAN_ID, notification, type)
        play(name)
        return START_NOT_STICKY
    }

    private fun audio() = getSystemService(Context.AUDIO_SERVICE) as AudioManager

    @Suppress("DEPRECATION")
    private fun play(name: String) {
        release()
        QuranAudio.stop()
        val audio = audio()
        // أثناء الرنين أو المكالمة: إشعار صامت بدل رفع الأذان فوق المكالمة.
        if (audio.mode != AudioManager.MODE_NORMAL) {
            Notifications.prayer(this, name, true)
            stopSelf()
            return
        }
        // يوقف الموسيقى والفيديو مؤقتاً. لو رُفض الطلب يُرفع الأذان مع ذلك.
        audio.requestAudioFocus(focus, AudioManager.STREAM_ALARM, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
        val chosen = Store.prefs(this).getString("adhan_uri", null)?.let(Uri::parse)
        val bundled = resources.getIdentifier("adhan_1", "raw", packageName)
        val sources = listOfNotNull(
            chosen,
            if (bundled != 0) Uri.parse("android.resource://$packageName/$bundled") else null,
        )
        // إذا تعذر فتح ملف (حُذف مثلاً) ننتقل إلى المصدر التالي.
        player = sources.firstNotNullOfOrNull { create(it) }
        val current = player
        if (current == null) {
            stopSelf()
            return
        }
        current.start()
        handler.postDelayed(timeout, MAX_DURATION)
    }

    private fun create(uri: Uri): MediaPlayer? {
        val candidate = MediaPlayer()
        return try {
            candidate.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build(),
            )
            candidate.setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
            candidate.setDataSource(applicationContext, uri)
            candidate.setOnCompletionListener { stopSelf() }
            candidate.prepare()
            candidate
        } catch (_: Exception) {
            candidate.release()
            null
        }
    }

    private fun release() {
        handler.removeCallbacks(timeout)
        player?.release()
        player = null
        @Suppress("DEPRECATION")
        audio().abandonAudioFocus(focus)
    }

    override fun onDestroy() {
        release()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        private const val ACTION_STOP = "dz.alsafa.app.STOP_ADHAN"
        private const val MAX_DURATION = 6 * 60_000L

        fun play(context: Context, name: String) {
            ContextCompat.startForegroundService(
                context, Intent(context, AdhanService::class.java).putExtra("name", name),
            )
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, AdhanService::class.java))
        }
    }
}
