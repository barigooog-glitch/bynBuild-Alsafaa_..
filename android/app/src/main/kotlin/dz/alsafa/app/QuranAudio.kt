package dz.alsafa.app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale

/** تلاوة آية بآية: من الملف المحمّل إن وجد، وإلا من everyayah.com. */
object QuranAudio {
    private var player: MediaPlayer? = null
    private var focus: AudioManager.OnAudioFocusChangeListener? = null
    private var manager: AudioManager? = null

    private fun name(surah: Int, ayah: Int) = String.format(Locale.US, "%03d%03d.mp3", surah, ayah)
    private fun remote(reciter: String, file: String) = "https://everyayah.com/data/$reciter/$file"
    private fun local(context: Context, reciter: String, file: String) =
        File(context.filesDir, "quran/$reciter/$file")

    @Suppress("DEPRECATION")
    fun play(context: Context, reciter: String, surah: Int, from: Int, to: Int) {
        stop()
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val listener = AudioManager.OnAudioFocusChangeListener { if (it < 0) stop() }
        audio.requestAudioFocus(listener, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
        manager = audio
        focus = listener
        next(context.applicationContext, reciter, surah, from, to)
    }

    private fun next(context: Context, reciter: String, surah: Int, ayah: Int, to: Int) {
        player?.release()
        player = null
        if (ayah > to) {
            stop()
            return
        }
        val file = name(surah, ayah)
        val saved = local(context, reciter, file)
        val current = MediaPlayer()
        player = current
        try {
            current.setAudioAttributes(
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build(),
            )
            current.setDataSource(context, if (saved.exists()) Uri.fromFile(saved) else Uri.parse(remote(reciter, file)))
            current.setOnPreparedListener { it.start() }
            current.setOnCompletionListener { next(context, reciter, surah, ayah + 1, to) }
            current.setOnErrorListener { _, _, _ ->
                stop()
                android.widget.Toast.makeText(context, Store.t(context, "تعذر تشغيل التلاوة", "Could not play recitation", "Lecture impossible"), android.widget.Toast.LENGTH_LONG).show()
                true
            }
            current.prepareAsync()
        } catch (_: Exception) {
            stop()
        }
    }

    @Suppress("DEPRECATION")
    fun stop() {
        player?.release()
        player = null
        focus?.let { manager?.abandonAudioFocus(it) }
        focus = null
    }

    /** يُستدعى خارج الخيط الرئيسي. الملف الناقص لا يُحفظ باسمه النهائي. */
    fun download(context: Context, reciter: String, surah: Int, to: Int) {
        for (ayah in 1..to) {
            val file = name(surah, ayah)
            val target = local(context, reciter, file)
            if (target.exists()) continue
            target.parentFile?.mkdirs()
            val part = File(target.path + ".part")
            val connection = URL(remote(reciter, file)).openConnection() as HttpURLConnection
            connection.connectTimeout = 15000
            connection.readTimeout = 30000
            try {
                connection.inputStream.use { input -> part.outputStream().use { input.copyTo(it) } }
                if (!part.renameTo(target)) throw java.io.IOException("rename failed")
            } finally {
                connection.disconnect()
                part.delete()
            }
        }
    }
}
