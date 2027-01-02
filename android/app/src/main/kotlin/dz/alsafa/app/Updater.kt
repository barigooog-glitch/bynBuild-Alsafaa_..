package dz.alsafa.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.provider.Settings
import java.io.File
import java.security.MessageDigest

/** فحص ملف التحديث وتثبيته عبر PackageInstaller الرسمي. */
object Updater {
    /** نتيجة آخر تثبيت؛ فارغة ما دام لم ينته. */
    @Volatile
    var status = ""

    @Volatile
    var sessionId = -1

    fun dir(context: Context) = File(context.cacheDir, "updates").apply { mkdirs() }

    @Suppress("DEPRECATION")
    private fun versionCode(info: PackageInfo): Long =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode
        else info.versionCode.toLong()

    fun appInfo(context: Context): Map<String, Any> {
        val info = context.packageManager.getPackageInfo(context.packageName, 0)
        return mapOf("version" to (info.versionName ?: ""), "build" to versionCode(info))
    }

    @Suppress("DEPRECATION")
    private fun signers(read: (Int) -> PackageInfo?): Set<Signature> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val found = read(PackageManager.GET_SIGNING_CERTIFICATES)?.signingInfo?.apkContentsSigners
            if (!found.isNullOrEmpty()) return found.toSet()
        }
        // بعض إصدارات أندرويد لا تملأ signingInfo لملف غير مثبت.
        return read(PackageManager.GET_SIGNATURES)?.signatures?.toSet() ?: emptySet()
    }

    private fun sha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                digest.update(buffer, 0, count)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(java.util.Locale.US, it) }
    }

    /** null إذا كان الملف سليماً، وإلا رمز سبب الرفض. */
    @Suppress("DEPRECATION")
    fun verify(context: Context, path: String, expected: String): String? {
        val file = File(path)
        if (file.canonicalFile.parentFile != dir(context).canonicalFile) return "hash"
        if (!file.isFile || !sha256(file).equals(expected, ignoreCase = true)) return "hash"
        val manager = context.packageManager
        val archive = manager.getPackageArchiveInfo(path, 0) ?: return "hash"
        if (archive.packageName != context.packageName) return "package"
        val installed = manager.getPackageInfo(context.packageName, 0)
        if (versionCode(archive) <= versionCode(installed)) return "older"
        val mine = signers { manager.getPackageInfo(context.packageName, it) }
        val theirs = signers { manager.getPackageArchiveInfo(path, it) }
        return if (mine.isNotEmpty() && mine == theirs) null else "signature"
    }

    fun canInstall(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            context.packageManager.canRequestPackageInstalls()

    fun openInstallSettings(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        context.startActivity(
            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${context.packageName}"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    /** أندرويد يغلق التطبيق عند تحديث نفسه؛ هذا الإشعار يعيد المستخدم إليه. */
    fun notifyInstalled(context: Context) {
        val prefs = Store.prefs(context)
        if (!prefs.getBoolean("update_installing", false)) return
        prefs.edit().remove("update_installing").apply()
        val manager = Notifications.manager(context)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    "alsafa_update", Store.t(context, "التحديثات", "Updates", "Mises à jour", "Güncellemeler", "Actualizaciones", "アップデート"),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            )
        }
        val version = appInfo(context)["version"]
        // رقم إشعار "تحديث متوفر" نفسه، فيحل محله.
        manager.notify(
            7105,
            Notifications.builder(context, "alsafa_update")
                .setContentTitle(Store.t(context, "تم تحديث AL SAFA", "AL SAFA updated", "AL SAFA mis à jour", "AL SAFA güncellendi", "AL SAFA actualizada", "AL SAFAを更新しました"))
                .setContentText(Store.t(context, "الإصدار $version — اضغط للفتح", "Version $version — tap to open", "Version $version — touchez pour ouvrir", "Sürüm $version — açmak için dokunun", "Versión $version — toca para abrir", "バージョン $version — タップして開く"))
                .setAutoCancel(true)
                .build(),
        )
    }

    fun install(context: Context, path: String) {
        Store.prefs(context).edit().putBoolean("update_installing", true).apply()
        val file = File(path)
        val installer = context.packageManager.packageInstaller
        status = ""
        sessionId = -1
        // جلسات قديمة لم تكتمل.
        for (old in installer.mySessions) {
            try {
                installer.abandonSession(old.sessionId)
            } catch (_: SecurityException) {
            }
        }
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(context.packageName)
        params.setSize(file.length())
        val id = installer.createSession(params)
        sessionId = id
        try {
            installer.openSession(id).use { session ->
                session.openWrite("base.apk", 0, file.length()).use { output ->
                    file.inputStream().use { it.copyTo(output) }
                    session.fsync(output)
                }
                // يضيف النظام بيانات النتيجة إلى الـ Intent، لذا يجب أن يكون قابلاً للتعديل.
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                    (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0)
                val callback = PendingIntent.getBroadcast(
                    context, id, Intent(context, InstallReceiver::class.java), flags,
                )
                session.commit(callback.intentSender)
            }
        } catch (e: Exception) {
            installer.abandonSession(id)
            throw e
        }
    }
}

class InstallReceiver : BroadcastReceiver() {
    @Suppress("DEPRECATION")
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != Updater.sessionId) return
        when (val code = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return
                context.startActivity(confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            PackageInstaller.STATUS_SUCCESS -> Updater.status = "success"
            PackageInstaller.STATUS_FAILURE_ABORTED -> Updater.status = "aborted"
            else -> Updater.status =
                intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: "code $code"
        }
    }
}
