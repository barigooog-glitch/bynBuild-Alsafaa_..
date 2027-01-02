package dz.alsafa.app

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private var pickResult: MethodChannel.Result? = null
    private var imageResult: MethodChannel.Result? = null
    private var notificationResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        io.flutter.plugin.common.EventChannel(flutterEngine.dartExecutor.binaryMessenger, "dz.alsafa.app/compass")
            .setStreamHandler(Compass(this))
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dz.alsafa.app/background")
            .setMethodCallHandler { call, result ->
                try {
                    handle(call, result)
                } catch (e: Exception) {
                    result.error("NATIVE", e.message, null)
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "sync" -> sync(call)
            "consumeLocate" -> {
                val locate = intent?.action == Notifications.ACTION_LOCATE
                if (locate) intent.action = Intent.ACTION_MAIN
                result.success(locate)
                return
            }
            "consumeUpdate" -> {
                val update = intent?.action == Notifications.ACTION_UPDATE
                if (update) intent.action = Intent.ACTION_MAIN
                result.success(update)
                return
            }
            "requestNotifications" -> {
                requestNotifications(result)
                return
            }
            "testNotification" -> Notifications.test(this)
            "testAdhan" -> AdhanService.play(this, Store.t(this, "(تجربة)", "(test)", "(test)", "(deneme)", "(prueba)", "（テスト）"))
            "stopAdhan" -> AdhanService.stop(this)
            "testVibration" -> AdhanVibration.play(this)
            "openExactAlarmSettings" -> openExactAlarmSettings()
            "openAppSettings" -> openSettings(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
            "nearbyMosques" -> startActivity(
                Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=" + Uri.encode(Store.t(this, "مسجد", "mosque", "mosquée", "cami", "mezquita", "モスク")))),
            )
            "setAdhan" -> Store.prefs(this).edit()
                .putString("adhan_uri", "android.resource://$packageName/raw/${call.argument<String>("res")}")
                .apply()
            "geo" -> {
                geo(call, result)
                return
            }
            "openUrl" -> startActivity(
                Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url"))),
            )
            "share" -> startActivity(
                Intent.createChooser(
                    Intent(Intent.ACTION_SEND).setType("text/plain")
                        .putExtra(Intent.EXTRA_TEXT, call.argument<String>("text")),
                    null,
                ),
            )
            "calendar" -> {
                val begin = call.argument<Number>("begin")!!.toLong()
                startActivity(
                    Intent(Intent.ACTION_INSERT)
                        .setData(android.provider.CalendarContract.Events.CONTENT_URI)
                        .putExtra(android.provider.CalendarContract.Events.TITLE, call.argument<String>("title"))
                        .putExtra(android.provider.CalendarContract.EXTRA_EVENT_BEGIN_TIME, begin)
                        .putExtra(android.provider.CalendarContract.EXTRA_EVENT_END_TIME, begin + 15 * 60_000L),
                )
            }
            "quranPlay" -> {
                AdhanService.stop(this)
                QuranAudio.play(this, call.argument<String>("reciter")!!, call.argument<Int>("surah")!!,
                    call.argument<Int>("from")!!, call.argument<Int>("to")!!)
            }
            "quranStop" -> QuranAudio.stop()
            "quranPause" -> QuranAudio.pause()
            "quranResume" -> QuranAudio.resume()
            "quranSkip" -> QuranAudio.skip(call.argument<Int>("direction")!!)
            "quranStatus" -> {
                result.success(QuranAudio.status())
                return
            }
            "quranDownload" -> {
                val reciter = call.argument<String>("reciter")!!
                val surah = call.argument<Int>("surah")!!
                val to = call.argument<Int>("to")!!
                Thread {
                    try {
                        QuranAudio.download(applicationContext, reciter, surah, to)
                        runOnUiThread { result.success(null) }
                    } catch (e: Exception) {
                        runOnUiThread { result.error("AUDIO", e.message, null) }
                    }
                }.start()
                return
            }
            "pickImage" -> {
                if (imageResult != null) {
                    result.success(null)
                    return
                }
                startActivityForResult(
                    Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*"),
                    IMAGE_REQUEST,
                )
                imageResult = result
                return
            }
            "shareImage" -> shareImage(call.argument<ByteArray>("png")!!)
            "pickAdhan" -> {
                pickAdhan(result)
                return
            }
            "appInfo" -> {
                result.success(Updater.appInfo(this))
                return
            }
            "scheduleUpdateCheck" -> UpdateCheckJob.schedule(applicationContext, call.argument<String>("repo")!!)
            "updateDir" -> {
                result.success(Updater.dir(this).absolutePath)
                return
            }
            "verifyApk" -> {
                val path = call.argument<String>("path")!!
                val sha = call.argument<String>("sha256")!!
                background(result) { Updater.verify(applicationContext, path, sha) }
                return
            }
            "canInstall" -> {
                result.success(Updater.canInstall(this))
                return
            }
            "openInstallSettings" -> Updater.openInstallSettings(this)
            "installApk" -> {
                val path = call.argument<String>("path")!!
                background(result) {
                    Updater.install(applicationContext, path)
                    null
                }
                return
            }
            "installStatus" -> {
                result.success(Updater.status)
                return
            }
            else -> {
                result.notImplemented()
                return
            }
        }
        result.success(null)
    }

    /** عمل ثقيل خارج خيط الواجهة. */
    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        Thread {
            try {
                val value = work()
                runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                runOnUiThread { result.error("UPDATE", e.message, null) }
            }
        }.start()
    }

    private fun sync(call: MethodCall) {
        val list = call.argument<List<Map<String, Any>>>("alarms") ?: emptyList()
        Store.prefs(this).edit()
            .putString("alarms", JSONArray(list.map { JSONObject(it) }).toString())
            .putBoolean("persistent_enabled", call.argument<Boolean>("persistent") ?: true)
            .putString("lang", call.argument<String>("lang") ?: "ar")
            .putString("city", call.argument<String>("city") ?: "")
            .putString("dates", JSONObject(call.argument<Map<String, String>>("dates") ?: emptyMap<String, String>()).toString())
            .putBoolean("silent", call.argument<Boolean>("silent") ?: true)
            .putBoolean("vibrate", call.argument<Boolean>("vibrate") ?: false)
            .apply()
        PrayerScheduler.scheduleNext(this)
        PrayerForegroundService.apply(this)
    }

    @Suppress("DEPRECATION")
    private fun geo(call: MethodCall, result: MethodChannel.Result) {
        val query = call.argument<String>("q")
        val lat = call.argument<Double>("lat")
        val lon = call.argument<Double>("lon")
        Thread {
            try {
                val coder = android.location.Geocoder(this, java.util.Locale(call.argument<String>("lang") ?: "ar"))
                val found = if (query != null) coder.getFromLocationName(query, 1)
                else coder.getFromLocation(lat!!, lon!!, 1)
                val place = found?.firstOrNull()?.let {
                    val town = it.locality ?: it.subAdminArea ?: it.adminArea
                    mapOf(
                        "name" to listOfNotNull(town, it.countryName).joinToString(if ((call.argument<String>("lang") ?: "ar") == "ar") "، " else ", "),
                        "code" to (it.countryCode ?: ""),
                        "lat" to it.latitude,
                        "lon" to it.longitude,
                    )
                }
                runOnUiThread { result.success(place) }
            } catch (e: Exception) {
                runOnUiThread { result.error("GEO", e.message, null) }
            }
        }.start()
    }

    /** لا يردّ إلا بعد إغلاق نافذة الإذن، حتى لا تتصادم مع نافذة إذن الموقع. */
    private fun requestNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
            notificationResult == null
        ) {
            notificationResult = result
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFICATION_REQUEST)
        } else {
            result.success(null)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        // تحتاجه إضافة الموقع لتستلم نتيجة إذنها.
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != NOTIFICATION_REQUEST) return
        notificationResult?.success(null)
        notificationResult = null
    }

    private fun openSettings(action: String) {
        startActivity(Intent(action, Uri.parse("package:$packageName")))
    }

    private fun openExactAlarmSettings() {
        // منذ أندرويد 13 يُمنح الإذن تلقائياً عبر USE_EXACT_ALARM.
        val needsScreen = Build.VERSION.SDK_INT == Build.VERSION_CODES.S ||
            Build.VERSION.SDK_INT == Build.VERSION_CODES.S_V2
        openSettings(
            if (needsScreen) Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM
            else Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        )
    }

    private fun pickAdhan(result: MethodChannel.Result) {
        if (pickResult != null) {
            result.success(null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("audio/*")
        startActivityForResult(intent, PICK_REQUEST)
        pickResult = result
    }

    private fun shareImage(png: ByteArray) {
        val dir = java.io.File(cacheDir, "cards").apply { mkdirs() }
        dir.listFiles()?.forEach { it.delete() }
        val file = java.io.File(dir, "al-safa-${System.currentTimeMillis()}.png")
        file.writeBytes(png)
        val uri = androidx.core.content.FileProvider.getUriForFile(this, "$packageName.cards", file)
        val send = Intent(Intent.ACTION_SEND).setType("image/png")
            .putExtra(Intent.EXTRA_STREAM, uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        send.clipData = android.content.ClipData.newRawUri("", uri)
        startActivity(Intent.createChooser(send, null).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == IMAGE_REQUEST) {
            val image = imageResult ?: return
            imageResult = null
            val picked = data?.data
            if (resultCode != Activity.RESULT_OK || picked == null) {
                image.success(null)
                return
            }
            try {
                image.success(contentResolver.openInputStream(picked)!!.use { it.readBytes() })
            } catch (e: Exception) {
                image.error("IMAGE", e.message, null)
            } catch (e: OutOfMemoryError) {
                image.error("IMAGE", "too large", null)
            }
            return
        }
        if (requestCode != PICK_REQUEST) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pickResult ?: return
        pickResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            Store.prefs(this).edit().putString("adhan_uri", uri.toString()).apply()
            result.success(displayName(uri))
        } catch (e: SecurityException) {
            result.error("AUDIO", e.message, null)
        }
    }

    private fun displayName(uri: Uri): String =
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        } ?: Store.t(this, "ملف صوتي", "Audio file", "Fichier audio", "Ses dosyası", "Archivo de audio", "音声ファイル")

    private companion object {
        const val NOTIFICATION_REQUEST = 10
        const val PICK_REQUEST = 11
        const val IMAGE_REQUEST = 12
    }
}
