package dz.alsafa.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Build
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/** فحص دوري في الخلفية: يكتفي بإشعار المستخدم، والتنزيل يتم داخل التطبيق. */
class UpdateCheckJob : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        Thread {
            try {
                check()
            } catch (_: Exception) {
                // بلا إنترنت أو رد غير متوقع: نعيد المحاولة في الدورة القادمة.
            }
            jobFinished(params, false)
        }.start()
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean = false

    private fun check() {
        val prefs = Store.prefs(this)
        val repo = prefs.getString("update_repo", null) ?: return
        val connection = URL("https://api.github.com/repos/$repo/releases/latest")
            .openConnection() as HttpURLConnection
        val release = try {
            connection.connectTimeout = 15_000
            connection.readTimeout = 15_000
            connection.setRequestProperty("Accept", "application/vnd.github+json")
            connection.setRequestProperty("User-Agent", "AL-SAFA")
            if (connection.responseCode != HttpURLConnection.HTTP_OK) return
            JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
        } finally {
            connection.disconnect()
        }
        val tag = release.optString("tag_name")
        val latest = parse(tag) ?: return
        val current = parse(Updater.appInfo(this)["version"] as String) ?: return
        if (!newer(latest, current) || prefs.getString("update_notified", null) == tag) return
        val assets = release.optJSONArray("assets") ?: return
        val hasApk = (0 until assets.length()).any {
            assets.getJSONObject(it).optString("name").endsWith(".apk", ignoreCase = true)
        }
        if (!hasApk) return
        notify(latest.joinToString("."))
        prefs.edit().putString("update_notified", tag).apply()
    }

    private fun parse(text: String): List<Int>? =
        Regex("""^\s*[vV]?(\d{1,9})\.(\d{1,9})\.(\d{1,9})(?:[+\-].*)?\s*$""")
            .find(text)?.groupValues?.drop(1)?.map { it.toInt() }

    private fun newer(a: List<Int>, b: List<Int>): Boolean {
        for (i in 0..2) if (a[i] != b[i]) return a[i] > b[i]
        return false
    }

    private fun notify(version: String) {
        val manager = Notifications.manager(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL, Store.t(this, "التحديثات", "Updates", "Mises à jour", "Güncellemeler", "Actualizaciones", "アップデート"),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            )
        }
        manager.notify(
            NOTIFICATION_ID,
            Notifications.builder(this, CHANNEL)
                .setContentTitle(Store.t(this, "تحديث جديد لتطبيق AL SAFA", "AL SAFA update available", "Mise à jour AL SAFA disponible", "AL SAFA güncellemesi var", "Actualización de AL SAFA disponible", "AL SAFAの更新があります"))
                .setContentText(Store.t(this, "الإصدار $version — اضغط للتحديث", "Version $version — tap to update", "Version $version — touchez pour mettre à jour", "Sürüm $version — güncellemek için dokunun", "Versión $version — toca para actualizar", "バージョン $version — タップして更新"))
                .setContentIntent(Notifications.openUpdate(this))
                .setAutoCancel(true)
                .build(),
        )
    }

    companion object {
        private const val JOB_ID = 7201
        private const val NOTIFICATION_ID = 7105
        private const val CHANNEL = "alsafa_update"

        fun schedule(context: Context, repo: String) {
            Store.prefs(context).edit().putString("update_repo", repo).apply()
            val scheduler = context.getSystemService(Context.JOB_SCHEDULER_SERVICE) as JobScheduler
            if (scheduler.getPendingJob(JOB_ID) != null) return
            scheduler.schedule(
                JobInfo.Builder(JOB_ID, ComponentName(context, UpdateCheckJob::class.java))
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                    .setPeriodic(12 * 60 * 60_000L)
                    .setPersisted(true)
                    .build(),
            )
        }
    }
}
