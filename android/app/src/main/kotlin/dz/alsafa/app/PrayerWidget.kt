package dz.alsafa.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import java.util.Date

/** ويدجت الصلاة القادمة. العدّ التنازلي يرسمه النظام دون استهلاك للبطارية. */
class PrayerWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { manager.updateAppWidget(it, views(context)) }
    }

    companion object {
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(context, PrayerWidget::class.java))
            if (ids.isEmpty()) return
            manager.updateAppWidget(ids, views(context))
        }

        private fun views(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.prayer_widget)
            val now = System.currentTimeMillis()
            // المنبه قد يصل قبل وقته بقليل: لا نعرض الصلاة التي أُذّن لها.
            val fired = Store.prefs(context).getLong("last_fired", 0L)
            val after = if (fired in now..now + 60_000L) fired else now
            val next = Store.next(context, after)
            if (next == null) {
                views.setTextViewText(R.id.widget_name, "AL SAFA")
                views.setTextViewText(R.id.widget_time, Store.t(context, "افتح التطبيق لتحديث المواقيت", "Open the app to update times", "Ouvrez l’application pour actualiser", "Vakitleri güncellemek için uygulamayı açın", "Abre la app para actualizar los horarios", "アプリを開いて時刻を更新してください"))
                views.setViewVisibility(R.id.widget_countdown, View.GONE)
            } else {
                views.setTextViewText(R.id.widget_name, Store.prayerName(context, next.name))
                views.setTextViewText(R.id.widget_time, android.text.format.DateFormat.getTimeFormat(context).format(Date(next.time)))
                views.setViewVisibility(R.id.widget_countdown, View.VISIBLE)
                val base = SystemClock.elapsedRealtime() + (next.time - now)
                views.setChronometerCountDown(R.id.widget_countdown, true)
                views.setChronometer(R.id.widget_countdown, base, null, true)
            }
            views.setTextViewText(R.id.widget_date, Store.hijri(context, now))
            context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
                it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                views.setOnClickPendingIntent(
                    R.id.widget_root,
                    PendingIntent.getActivity(context, 200, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE),
                )
            }
            return views
        }
    }
}
