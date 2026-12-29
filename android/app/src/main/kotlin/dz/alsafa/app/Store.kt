package dz.alsafa.app

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray

data class Prayer(val name: String, val time: Long, val adhan: Boolean)

object Store {
    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences("alsafa", Context.MODE_PRIVATE)

    fun persistent(context: Context) = prefs(context).getBoolean("persistent_enabled", false)

    fun alarms(context: Context): List<Prayer> {
        val array = JSONArray(prefs(context).getString("alarms", "[]") ?: "[]")
        return (0 until array.length()).mapNotNull { i ->
            array.optJSONObject(i)?.let {
                Prayer(it.optString("name"), it.optLong("time"), it.optBoolean("adhan", true))
            }
        }
    }

    fun next(context: Context, after: Long): Prayer? =
        alarms(context).firstOrNull { it.time > after }
}
