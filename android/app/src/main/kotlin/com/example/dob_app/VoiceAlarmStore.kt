package com.example.dob_app

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class VoiceSettingsData(
    val enabled: Boolean = true,
    val languageCode: String = "en-IN",
    val speechRate: Float = 0.48f,
    val volume: Float = 1.0f,
    val allowBirthdays: Boolean = true,
    val allowAnniversaries: Boolean = true,
    val allowSpecialDates: Boolean = true,
    val allowUpcomingReminders: Boolean = true,
    val playWhenBackground: Boolean = true,
    val playWhenLocked: Boolean = true
) {
    fun shouldSpeakFor(occasionType: String, daysBefore: Int): Boolean {
        if (!enabled) return false
        if (daysBefore > 0 && !allowUpcomingReminders) return false
        return when (occasionType.lowercase()) {
            "birthday" -> allowBirthdays
            "anniversary", "marriage" -> allowAnniversaries
            else -> allowSpecialDates
        }
    }

    fun toJson(): JSONObject {
        return JSONObject().apply {
            put("enabled", enabled)
            put("languageCode", languageCode)
            put("speechRate", speechRate.toDouble())
            put("volume", volume.toDouble())
            put("allowBirthdays", allowBirthdays)
            put("allowAnniversaries", allowAnniversaries)
            put("allowSpecialDates", allowSpecialDates)
            put("allowUpcomingReminders", allowUpcomingReminders)
            put("playWhenBackground", playWhenBackground)
            put("playWhenLocked", playWhenLocked)
        }
    }

    companion object {
        fun fromJson(json: JSONObject?): VoiceSettingsData {
            if (json == null) return VoiceSettingsData()
            return VoiceSettingsData(
                enabled = json.optBoolean("enabled", true),
                languageCode = json.optString("languageCode", "en-IN"),
                speechRate = json.optDouble("speechRate", 0.48).toFloat().coerceIn(0.25f, 0.85f),
                volume = json.optDouble("volume", 1.0).toFloat().coerceIn(0.0f, 1.0f),
                allowBirthdays = json.optBoolean("allowBirthdays", true),
                allowAnniversaries = json.optBoolean("allowAnniversaries", true),
                allowSpecialDates = json.optBoolean("allowSpecialDates", true),
                allowUpcomingReminders = json.optBoolean("allowUpcomingReminders", true),
                playWhenBackground = json.optBoolean("playWhenBackground", true),
                playWhenLocked = json.optBoolean("playWhenLocked", true)
            )
        }

        fun fromMap(map: Map<*, *>?): VoiceSettingsData {
            if (map == null) return VoiceSettingsData()
            return VoiceSettingsData(
                enabled = (map["enabled"] as? Boolean) ?: true,
                languageCode = (map["languageCode"] as? String) ?: "en-IN",
                speechRate = ((map["speechRate"] as? Number)?.toFloat() ?: 0.48f).coerceIn(0.25f, 0.85f),
                volume = ((map["volume"] as? Number)?.toFloat() ?: 1.0f).coerceIn(0.0f, 1.0f),
                allowBirthdays = (map["allowBirthdays"] as? Boolean) ?: true,
                allowAnniversaries = (map["allowAnniversaries"] as? Boolean) ?: true,
                allowSpecialDates = (map["allowSpecialDates"] as? Boolean) ?: true,
                allowUpcomingReminders = (map["allowUpcomingReminders"] as? Boolean) ?: true,
                playWhenBackground = (map["playWhenBackground"] as? Boolean) ?: true,
                playWhenLocked = (map["playWhenLocked"] as? Boolean) ?: true
            )
        }
    }
}

data class VoiceAlarmItem(
    val id: Int,
    val triggerAtEpochMs: Long,
    val speechText: String,
    val occasionType: String,
    val daysBefore: Int,
    val dedupeKey: String,
    val baseMonth: Int = 0,
    val baseDay: Int = 0,
    val targetHour: Int = -1,
    val targetMinute: Int = -1
) {
    fun toJson(): JSONObject {
        return JSONObject().apply {
            put("id", id)
            put("triggerAtEpochMs", triggerAtEpochMs)
            put("speechText", speechText)
            put("occasionType", occasionType)
            put("daysBefore", daysBefore)
            put("dedupeKey", dedupeKey)
            put("baseMonth", baseMonth)
            put("baseDay", baseDay)
            put("targetHour", targetHour)
            put("targetMinute", targetMinute)
        }
    }

    companion object {
        fun fromJson(json: JSONObject): VoiceAlarmItem {
            return VoiceAlarmItem(
                id = json.optInt("id", 0),
                triggerAtEpochMs = json.optLong("triggerAtEpochMs", 0L),
                speechText = json.optString("speechText", ""),
                occasionType = json.optString("occasionType", "other"),
                daysBefore = json.optInt("daysBefore", 0),
                dedupeKey = json.optString("dedupeKey", ""),
                baseMonth = json.optInt("baseMonth", 0),
                baseDay = json.optInt("baseDay", 0),
                targetHour = json.optInt("targetHour", -1),
                targetMinute = json.optInt("targetMinute", -1)
            )
        }

        fun fromMap(map: Map<*, *>): VoiceAlarmItem {
            return VoiceAlarmItem(
                id = (map["id"] as? Number)?.toInt() ?: 0,
                triggerAtEpochMs = (map["triggerAtEpochMs"] as? Number)?.toLong() ?: 0L,
                speechText = (map["speechText"] as? String) ?: "",
                occasionType = (map["occasionType"] as? String) ?: "other",
                daysBefore = (map["daysBefore"] as? Number)?.toInt() ?: 0,
                dedupeKey = (map["dedupeKey"] as? String) ?: "",
                baseMonth = (map["baseMonth"] as? Number)?.toInt() ?: 0,
                baseDay = (map["baseDay"] as? Number)?.toInt() ?: 0,
                targetHour = (map["targetHour"] as? Number)?.toInt() ?: -1,
                targetMinute = (map["targetMinute"] as? Number)?.toInt() ?: -1
            )
        }
    }
}

object VoiceAlarmStore {
    private const val PREFS_NAME = "voice_assistant_native_prefs"
    private const val KEY_SETTINGS = "voice_settings_json"
    private const val KEY_ALARMS = "voice_alarms_json"
    private const val KEY_FOREGROUND = "is_app_foreground"
    private const val KEY_SPOKEN_PREFIX = "spoken_ts_"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun setAppForeground(context: Context, isForeground: Boolean) {
        prefs(context).edit().putBoolean(KEY_FOREGROUND, isForeground).apply()
    }

    fun isAppForeground(context: Context): Boolean {
        return prefs(context).getBoolean(KEY_FOREGROUND, false)
    }

    fun saveSettings(context: Context, settings: VoiceSettingsData) {
        prefs(context).edit().putString(KEY_SETTINGS, settings.toJson().toString()).apply()
    }

    fun loadSettings(context: Context): VoiceSettingsData {
        val raw = prefs(context).getString(KEY_SETTINGS, null) ?: return VoiceSettingsData()
        return try {
            VoiceSettingsData.fromJson(JSONObject(raw))
        } catch (_: Exception) {
            VoiceSettingsData()
        }
    }

    fun saveAlarms(context: Context, alarms: List<VoiceAlarmItem>) {
        val arr = JSONArray()
        for (alarm in alarms) {
            arr.put(alarm.toJson())
        }
        prefs(context).edit().putString(KEY_ALARMS, arr.toString()).apply()
    }

    fun loadAlarms(context: Context): List<VoiceAlarmItem> {
        val raw = prefs(context).getString(KEY_ALARMS, null) ?: return emptyList()
        val result = mutableListOf<VoiceAlarmItem>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                result.add(VoiceAlarmItem.fromJson(obj))
            }
        } catch (_: Exception) {
        }
        return result
    }

    fun markSpoken(context: Context, dedupeKey: String) {
        if (dedupeKey.isBlank()) return
        prefs(context).edit()
            .putLong("$KEY_SPOKEN_PREFIX$dedupeKey", System.currentTimeMillis())
            .apply()
    }

    fun wasSpokenRecently(context: Context, dedupeKey: String): Boolean {
        if (dedupeKey.isBlank()) return false
        val ts = prefs(context).getLong("$KEY_SPOKEN_PREFIX$dedupeKey", 0L)
        if (ts == 0L) return false
        val diff = System.currentTimeMillis() - ts
        return diff in 0..90_000L
    }
}
