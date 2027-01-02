package dz.alsafa.app

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray

data class Prayer(val name: String, val time: Long, val adhan: Boolean)

object Store {
    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences("alsafa", Context.MODE_PRIVATE)

    /** يختار النص حسب لغة التطبيق. */
    fun t(context: Context, ar: String, en: String, fr: String, tr: String, es: String, ja: String): String =
        when (prefs(context).getString("lang", "ar")) {
            "en" -> en
            "fr" -> fr
            "tr" -> tr
            "es" -> es
            "ja" -> ja
            else -> ar
        }

    fun prayerName(context: Context, ar: String): String {
        val latin = mapOf("الفجر" to "Fajr", "الظهر" to "Dhuhr", "العصر" to "Asr",
            "المغرب" to "Maghrib", "العشاء" to "Isha")[ar] ?: return ar
        val turkish = mapOf("Fajr" to "Sabah", "Dhuhr" to "Öğle", "Asr" to "İkindi",
            "Maghrib" to "Akşam", "Isha" to "Yatsı").getValue(latin)
        val japanese = mapOf("Fajr" to "ファジュル", "Dhuhr" to "ズフル", "Asr" to "アスル",
            "Maghrib" to "マグリブ", "Isha" to "イシャー").getValue(latin)
        return t(context, ar, latin, latin, turkish, latin, japanese)
    }

    fun prayerTitle(context: Context, name: String): String {
        val p = prayerName(context, name)
        return t(context, "حان الآن وقت صلاة $p", "It is time for $p prayer", "C’est l’heure de la prière $p", "$p namazı vakti girdi", "Es la hora de la oración de $p", "${p}の礼拝の時刻です")
    }

    fun persistent(context: Context) = prefs(context).getBoolean("persistent_enabled", false)

    fun alarms(context: Context): List<Prayer> {
        val array = JSONArray(prefs(context).getString("alarms", "[]") ?: "[]")
        return (0 until array.length()).mapNotNull { i ->
            array.optJSONObject(i)?.let {
                Prayer(it.optString("name"), it.optLong("time"), it.optBoolean("adhan", true))
            }
        }
    }

    fun hijri(context: Context, now: Long): String {
        val key = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date(now))
        return org.json.JSONObject(prefs(context).getString("dates", "{}") ?: "{}").optString(key)
    }

    fun previous(context: Context, now: Long): Prayer? =
        alarms(context).lastOrNull { it.time <= now }

    fun next(context: Context, after: Long): Prayer? =
        alarms(context).firstOrNull { it.time > after }
}
