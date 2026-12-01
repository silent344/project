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

    override fun onResume() {
        super.onResume()
        VoiceAlarmStore.setAppForeground(applicationContext, true)
    }

    override fun onPause() {
        VoiceAlarmStore.setAppForeground(applicationContext, false)
        super.onPause()
    }

    override fun onDestroy() {
        VoiceAlarmStore.setAppForeground(applicationContext, false)
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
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

                    else -> result.notImplemented()
                }
            }
    }
}
