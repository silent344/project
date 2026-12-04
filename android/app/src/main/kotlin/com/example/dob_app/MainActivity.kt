package com.example.dob_app

import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.dob_app/voice_assistant"
    private val prefsName = "rimmi_native_prefs"
    private val bgWakeKey = "bg_wake_enabled"
    private var voiceChannel: MethodChannel? = null

    private fun isRimmiBgWakeEnabled(): Boolean {
        return getSharedPreferences(prefsName, Context.MODE_PRIVATE)
            .getBoolean(bgWakeKey, false)
    }

    private fun setRimmiBgWakeEnabled(enabled: Boolean) {
        getSharedPreferences(prefsName, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(bgWakeKey, enabled)
            .apply()
    }

    override fun onResume() {
        super.onResume()
        VoiceAlarmStore.setAppForeground(applicationContext, true)
        if (RimmiWakeService.isServiceRunning) {
            RimmiWakeService.sendAction(applicationContext, RimmiWakeService.ACTION_PAUSE)
        }
    }

    override fun onPause() {
        VoiceAlarmStore.setAppForeground(applicationContext, false)
        if (isRimmiBgWakeEnabled() && RimmiWakeService.hasMicPermission(applicationContext)) {
            RimmiWakeService.sendAction(applicationContext, RimmiWakeService.ACTION_START)
        }
        super.onPause()
    }

    override fun onDestroy() {
        VoiceAlarmStore.setAppForeground(applicationContext, false)
        RimmiWakeService.transcriptCallback = null
        RimmiWakeService.stopCallback = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        voiceChannel = channel

        RimmiWakeService.transcriptCallback = { transcript ->
            runOnUiThread {
                voiceChannel?.invokeMethod("onNativeRimmiTranscript", transcript)
            }
        }
        RimmiWakeService.stopCallback = {
            setRimmiBgWakeEnabled(false)
            runOnUiThread {
                voiceChannel?.invokeMethod("onNativeRimmiStopped", null)
            }
        }

        channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveVoiceSettings" -> {
                        val map = call.arguments as? Map<*, *>
                        val settings = VoiceSettingsData.fromMap(map)
                        VoiceAlarmStore.saveSettings(applicationContext, settings)
                        result.success(true)
                    }

                    "syncVoiceAlarms" -> {
                        val args = call.arguments as? Map<*, *>
                        val settings = VoiceSettingsData.fromMap(args?.get("settings") as? Map<*, *>)
                        val rawAlarms = args?.get("alarms") as? List<*> ?: emptyList<Any>()
                        val alarms = rawAlarms.mapNotNull { item ->
                            (item as? Map<*, *>)?.let { VoiceAlarmItem.fromMap(it) }
                        }
                        VoiceAlarmScheduler.syncAlarms(applicationContext, alarms, settings)
                        result.success(true)
                    }

                    "scheduleSingleVoiceAlarm" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args != null) {
                            val alarm = VoiceAlarmItem.fromMap(args)
                            val settings = VoiceAlarmStore.loadSettings(applicationContext)
                            if (settings.shouldSpeakFor(alarm.occasionType, alarm.daysBefore)) {
                                VoiceAlarmScheduler.scheduleAlarm(applicationContext, alarm)
                            }
                        }
                        result.success(true)
                    }

                    "cancelAllVoiceAlarms" -> {
                        VoiceAlarmScheduler.cancelAll(applicationContext)
                        result.success(true)
                    }

                    "wasTriggerRecentlySpoken" -> {
                        val args = call.arguments as? Map<*, *>
                        val key = args?.get("dedupeKey") as? String ?: ""
                        result.success(VoiceAlarmStore.wasSpokenRecently(applicationContext, key))
                    }

                    "markTriggerSpoken" -> {
                        val args = call.arguments as? Map<*, *>
                        val key = args?.get("dedupeKey") as? String ?: ""
                        VoiceAlarmStore.markSpoken(applicationContext, key)
                        result.success(true)
                    }

                    "getDiagnostics" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
                        val batteryIgnored = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && pm != null) {
                            pm.isIgnoringBatteryOptimizations(packageName)
                        } else {
                            true
                        }
                        val am = getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                        val exactAllowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && am != null) {
                            am.canScheduleExactAlarms()
                        } else {
                            true
                        }
                        result.success(
                            mapOf(
                                "batteryOptimizationIgnored" to batteryIgnored,
                                "exactAlarmAllowed" to exactAllowed
                            )
                        )
                    }

                    "openBatteryOptimizationSettings" -> {
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                                }
                                startActivity(intent)
                            }
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    "setRimmiBackgroundWake" -> {
                        val args = call.arguments as? Map<*, *>
                        val enabled = (args?.get("enabled") as? Boolean) ?: false
                        val hasPerm = RimmiWakeService.hasMicPermission(applicationContext)
                        if (enabled && hasPerm) {
                            setRimmiBgWakeEnabled(true)
                            RimmiWakeService.sendAction(
                                applicationContext,
                                RimmiWakeService.ACTION_START
                            )
                            result.success(mapOf("started" to true, "hasPermission" to true))
                        } else {
                            setRimmiBgWakeEnabled(false)
                            if (RimmiWakeService.isServiceRunning) {
                                RimmiWakeService.sendAction(
                                    applicationContext,
                                    RimmiWakeService.ACTION_STOP
                                )
                            }
                            result.success(mapOf("started" to false, "hasPermission" to hasPerm))
                        }
                    }

                    "resumeNativeWakeListening" -> {
                        if (RimmiWakeService.isServiceRunning) {
                            RimmiWakeService.sendAction(
                                applicationContext,
                                RimmiWakeService.ACTION_RESUME
                            )
                        }
                        result.success(true)
                    }

                    "isRimmiWakeRunning" -> {
                        result.success(RimmiWakeService.isServiceRunning)
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
