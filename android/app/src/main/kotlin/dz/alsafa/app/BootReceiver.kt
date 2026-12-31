package dz.alsafa.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** يستعيد المنبه والإشعار بعد الإقلاع أو التحديث أو تغيير الساعة. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        PrayerScheduler.scheduleNext(context)
        PrayerForegroundService.apply(context)
        if (intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) Updater.notifyInstalled(context)
    }

    companion object {
        const val ACTION_RESTORE = "dz.alsafa.app.RESTORE"
    }
}
