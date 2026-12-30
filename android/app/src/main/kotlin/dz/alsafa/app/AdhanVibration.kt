package dz.alsafa.app

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/** اهتزاز لمرة واحدة عند دخول وقت الصلاة: نبضتان ثم نبضة أطول وأقوى. */
object AdhanVibration {
    // بالمللي ثانية: انتظار، اهتزاز، سكون، اهتزاز، سكون، اهتزاز.
    private val TIMINGS = longArrayOf(0, 200, 150, 200, 150, 700)
    private val AMPLITUDES = intArrayOf(0, 140, 0, 190, 0, 255)

    fun enabled(context: Context) = Store.prefs(context).getBoolean("vibrate", false)

    @Suppress("DEPRECATION")
    fun play(context: Context) {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (!vibrator.hasVibrator()) return
        // الاستعمال "منبه" يسمح بالاهتزاز والتطبيق في الخلفية.
        val audio = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            vibrator.vibrate(TIMINGS, -1, audio)
            return
        }
        val effect = VibrationEffect.createWaveform(TIMINGS, AMPLITUDES, -1)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_ALARM))
        } else {
            vibrator.vibrate(effect, audio)
        }
    }
}
