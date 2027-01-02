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

    // حالة التلاوة الجارية، تقرؤها واجهة المشغل.
    private var appContext: Context? = null
    private var reciterNow = ""
    private var surahNow = 0
    private var ayahNow = 0
    private var last = 0
    private var prepared = false
    private var paused = false

    /** قراء تتوفر تلاوتهم ملفاً واحداً لكل سورة (mp3quran.net). */
    private val wholeSurah = mapOf(
        "abdelaziz_sheim_warsh" to "https://cdn.mp3quran.net/download/audio/abdelaziz-sheim/r1/",
    )

    private fun name(reciter: String, surah: Int, ayah: Int) =
        if (reciter in wholeSurah) String.format(Locale.US, "%03d.mp3", surah)
        else String.format(Locale.US, "%03d%03d.mp3", surah, ayah)

    private fun remote(reciter: String, file: String) =
        (wholeSurah[reciter] ?: "https://everyayah.com/data/$reciter/") + file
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
        val whole = reciter in wholeSurah
        next(context.applicationContext, reciter, surah, if (whole) 1 else from, if (whole) 1 else to)
    }

    /** null عندما لا توجد تلاوة. */
    fun status(): Map<String, Any>? {
        val current = player ?: return null
        return mapOf(
            "reciter" to reciterNow,
            "surah" to surahNow,
            "ayah" to ayahNow,
            "whole" to (reciterNow in wholeSurah),
            "loading" to !prepared,
            "paused" to paused,
            "position" to if (prepared) current.currentPosition else 0,
            "duration" to if (prepared) current.duration else 0,
        )
    }

    fun pause() {
        val current = player ?: return
        paused = true
        if (prepared) current.pause()
    }

    fun resume() {
        val current = player ?: return
        paused = false
        if (prepared) current.start()
    }

    /** آية قبل أو بعد؛ وفي تلاوة السورة الكاملة 15 ثانية. */
    fun skip(direction: Int) {
        val current = player ?: return
        val context = appContext ?: return
        if (reciterNow in wholeSurah) {
            if (prepared) current.seekTo((current.currentPosition + direction * 15000).coerceIn(0, current.duration))
            return
        }
        paused = false
        next(context, reciterNow, surahNow, (ayahNow + direction).coerceIn(1, last), last)
    }

    private fun next(context: Context, reciter: String, surah: Int, ayah: Int, to: Int) {
        player?.release()
        player = null
        if (ayah > to) {
            stop()
            return
        }
        appContext = context
        reciterNow = reciter
        surahNow = surah
        ayahNow = ayah
        last = to
        prepared = false
        val file = name(reciter, surah, ayah)
        val saved = local(context, reciter, file)
        val current = MediaPlayer()
        player = current
        try {
            current.setAudioAttributes(
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build(),
            )
            current.setDataSource(context, if (saved.exists()) Uri.fromFile(saved) else Uri.parse(remote(reciter, file)))
            current.setOnPreparedListener {
                prepared = true
                if (!paused) it.start()
            }
            current.setOnCompletionListener { next(context, reciter, surah, ayah + 1, to) }
            current.setOnErrorListener { _, _, _ ->
                stop()
                android.widget.Toast.makeText(context, Store.t(context, "تعذر تشغيل التلاوة", "Could not play recitation", "Lecture impossible", "Tilavet çalınamadı", "No se pudo reproducir la recitación", "読誦を再生できません"), android.widget.Toast.LENGTH_LONG).show()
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
        prepared = false
        paused = false
        focus?.let { manager?.abandonAudioFocus(it) }
        focus = null
    }

    /** يُستدعى خارج الخيط الرئيسي. الملف الناقص لا يُحفظ باسمه النهائي. */
    fun download(context: Context, reciter: String, surah: Int, to: Int) {
        for (ayah in 1..(if (reciter in wholeSurah) 1 else to)) {
            val file = name(reciter, surah, ayah)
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
