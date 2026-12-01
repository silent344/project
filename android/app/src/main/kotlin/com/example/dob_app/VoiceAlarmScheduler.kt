package com.example.dob_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

object VoiceAlarmScheduler {
    private const val ACTION_VOICE_ALARM = "com.example.dob_app.ACTION_VOICE_ALARM"

    private fun buildPendingIntent(
        context: Context,
        alarm: VoiceAlarmItem
    ): PendingIntent {
        val intent = Intent(context.applicationContext, VoiceReminderReceiver::class.java).apply {
            action = ACTION_VOICE_ALARM
            putExtra("id", alarm.id)
            putExtra("speechText", alarm.speechText)
            putExtra("occasionType", alarm.occasionType)
            putExtra("daysBefore", alarm.daysBefore)
            putExtra("dedupeKey", alarm.dedupeKey)
            putExtra("triggerAtEpochMs", alarm.triggerAtEpochMs)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context.applicationContext, alarm.id, intent, flags)
    }

    private fun buildCancelPendingIntent(context: Context, id: Int): PendingIntent {
        val intent = Intent(context.applicationContext, VoiceReminderReceiver::class.java).apply {
            action = ACTION_VOICE_ALARM
        }
        val flags = PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context.applicationContext, id, intent, flags)
            ?: PendingIntent.getBroadcast(
                context.applicationContext,
                id,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
    }

    fun scheduleAlarm(context: Context, alarm: VoiceAlarmItem) {
        if (alarm.speechText.isBlank()) return
        val now = System.currentTimeMillis()
        if (alarm.triggerAtEpochMs <= now) return

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pendingIntent = buildPendingIntent(context, alarm)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val showIntent = Intent(context.applicationContext, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                val showPi = PendingIntent.getActivity(
                    context.applicationContext,
                    alarm.id,
                    showIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                val info = AlarmManager.AlarmClockInfo(alarm.triggerAtEpochMs, showPi)
                alarmManager.setAlarmClock(info, pendingIntent)
                return
            }
        } catch (_: SecurityException) {
        } catch (_: Exception) {
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    alarm.triggerAtEpochMs,
                    pendingIntent
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    alarm.triggerAtEpochMs,
                    pendingIntent
                )
            }
        } catch (_: SecurityException) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        alarm.triggerAtEpochMs,
                        pendingIntent
                    )
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, alarm.triggerAtEpochMs, pendingIntent)
                }
            } catch (_: Exception) {
            }
        }
    }

    fun syncAlarms(context: Context, alarms: List<VoiceAlarmItem>, settings: VoiceSettingsData) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        val previous = VoiceAlarmStore.loadAlarms(context)
        val newIds = alarms.map { it.id }.toSet()

        if (alarmManager != null) {
            for (old in previous) {
                if (!newIds.contains(old.id)) {
                    try {
                        alarmManager.cancel(buildCancelPendingIntent(context, old.id))
                    } catch (_: Exception) {
                    }
                }
            }
        }

        VoiceAlarmStore.saveSettings(context, settings)
        VoiceAlarmStore.saveAlarms(context, alarms)

        if (!settings.enabled) {
            cancelScheduledPendingIntentsOnly(context, alarms)
            return
        }

        for (alarm in alarms) {
            if (settings.shouldSpeakFor(alarm.occasionType, alarm.daysBefore)) {
                scheduleAlarm(context, alarm)
            } else if (alarmManager != null) {
                try {
                    alarmManager.cancel(buildCancelPendingIntent(context, alarm.id))
                } catch (_: Exception) {
                }
            }
        }
    }

    private fun cancelScheduledPendingIntentsOnly(context: Context, alarms: List<VoiceAlarmItem>) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        for (alarm in alarms) {
            try {
                alarmManager.cancel(buildCancelPendingIntent(context, alarm.id))
            } catch (_: Exception) {
            }
        }
    }

    fun cancelAll(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        val previous = VoiceAlarmStore.loadAlarms(context)
        if (alarmManager != null) {
            for (old in previous) {
                try {
                    alarmManager.cancel(buildCancelPendingIntent(context, old.id))
                } catch (_: Exception) {
                }
            }
        }
        VoiceAlarmStore.saveAlarms(context, emptyList())
    }

    fun rescheduleAll(context: Context) {
        val settings = VoiceAlarmStore.loadSettings(context)
        if (!settings.enabled) return
        val stored = VoiceAlarmStore.loadAlarms(context)
        if (stored.isEmpty()) return

        val updated = stored.map { alarm ->
            if (alarm.baseMonth in 1..12 && alarm.baseDay in 1..31 && alarm.targetHour in 0..23) {
                val recomputedMs = computeNextTriggerMs(
                    month = alarm.baseMonth,
                    day = alarm.baseDay,
                    daysBefore = alarm.daysBefore,
                    hour = alarm.targetHour,
                    minute = alarm.targetMinute
                )
                alarm.copy(triggerAtEpochMs = recomputedMs)
            } else {
                alarm
            }
        }

        VoiceAlarmStore.saveAlarms(context, updated)
        for (alarm in updated) {
            if (settings.shouldSpeakFor(alarm.occasionType, alarm.daysBefore)) {
                scheduleAlarm(context, alarm)
            }
        }
    }

    private fun isLeapYear(year: Int): Boolean {
        return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0)
    }

    private fun computeNextTriggerMs(
        month: Int,
        day: Int,
        daysBefore: Int,
        hour: Int,
        minute: Int
    ): Long {
        val now = Calendar.getInstance()
        val year = now.get(Calendar.YEAR)

        fun buildForYear(targetYear: Int): Calendar {
            val effectiveDay = if (month == 2 && day == 29 && !isLeapYear(targetYear)) 28 else day
            val cal = Calendar.getInstance().apply {
                set(Calendar.YEAR, targetYear)
                set(Calendar.MONTH, month - 1)
                set(Calendar.DAY_OF_MONTH, effectiveDay)
                add(Calendar.DAY_OF_YEAR, -daysBefore)
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            return cal
        }

        var candidate = buildForYear(year)
        if (candidate.timeInMillis <= now.timeInMillis) {
            candidate = buildForYear(year + 1)
        }
        return candidate.timeInMillis
    }
}
