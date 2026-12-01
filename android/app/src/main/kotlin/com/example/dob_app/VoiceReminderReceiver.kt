package com.example.dob_app

import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager

class VoiceReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val speechText = intent.getStringExtra("speechText") ?: return
        if (speechText.isBlank()) return

        val occasionType = intent.getStringExtra("occasionType") ?: "other"
        val daysBefore = intent.getIntExtra("daysBefore", 0)
        val dedupeKey = intent.getStringExtra("dedupeKey") ?: ""

        val settings = VoiceAlarmStore.loadSettings(context)
        if (!settings.shouldSpeakFor(occasionType, daysBefore)) {
            return
        }

        // Foreground app handles its own announcement cleanly via FlutterTts + UI banner
        if (VoiceAlarmStore.isAppForeground(context)) {
            return
        }

        if (!settings.playWhenBackground) {
            return
        }

        val keyguardManager = context.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        val powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val isLocked = (keyguardManager?.isKeyguardLocked == true) ||
            (powerManager != null && !powerManager.isInteractive)

        if (isLocked && !settings.playWhenLocked) {
            return
        }

        if (VoiceAlarmStore.wasSpokenRecently(context, dedupeKey)) {
            return
        }
        VoiceAlarmStore.markSpoken(context, dedupeKey)

        val serviceIntent = Intent(context.applicationContext, VoicePlaybackService::class.java).apply {
            putExtra("speechText", speechText)
            putExtra("languageCode", settings.languageCode)
            putExtra("speechRate", settings.speechRate)
            putExtra("volume", settings.volume)
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.applicationContext.startForegroundService(serviceIntent)
            } else {
                context.applicationContext.startService(serviceIntent)
            }
        } catch (_: Throwable) {
            // Gracefully degrade when OEM / OS restricts background FGS start;
            // the standard reminder notification with Play Voice action remains visible.
        }
    }
}
