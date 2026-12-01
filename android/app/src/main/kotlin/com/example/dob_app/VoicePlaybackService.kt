package com.example.dob_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.core.app.NotificationCompat
import java.util.Locale

class VoicePlaybackService : Service(), TextToSpeech.OnInitListener {
    companion object {
        private const val CHANNEL_ID = "voice_playback_service_v1"
        private const val CHANNEL_NAME = "Voice Reminder Playback"
        private const val FOREGROUND_ID = 948271
        const val ACTION_STOP = "com.example.dob_app.ACTION_STOP_VOICE"
    }

    private var tts: TextToSpeech? = null
    private var audioManager: AudioManager? = null
    private var focusRequest: AudioFocusRequest? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private val handler = Handler(Looper.getMainLooper())

    private var pendingText: String = ""
    private var languageCode: String = "en-IN"
    private var speechRate: Float = 0.48f
    private var volume: Float = 1.0f
    private var hasTriggeredSpeak = false

    private val timeoutRunnable = Runnable {
        cleanupAndStop()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            cleanupAndStop()
            return START_NOT_STICKY
        }

        pendingText = intent?.getStringExtra("speechText") ?: ""
        languageCode = intent?.getStringExtra("languageCode") ?: "en-IN"
        speechRate = (intent?.getFloatExtra("speechRate", 0.48f) ?: 0.48f).coerceIn(0.25f, 0.85f)
        volume = (intent?.getFloatExtra("volume", 1.0f) ?: 1.0f).coerceIn(0.0f, 1.0f)

        ensureChannel()
        val notification = buildNotification()

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    FOREGROUND_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else {
                startForeground(FOREGROUND_ID, notification)
            }
        } catch (_: Throwable) {
            stopSelf()
            return START_NOT_STICKY
        }

        if (pendingText.isBlank()) {
            cleanupAndStop()
            return START_NOT_STICKY
        }

        acquireShortWakeLock()
        handler.removeCallbacksAndMessages(null)
        handler.postDelayed(timeoutRunnable, 28_000L)

        // Wait ~1.8s so the notification sound finishes cleanly before speaking
        handler.postDelayed({
            if (!hasTriggeredSpeak) {
                hasTriggeredSpeak = true
                try {
                    tts = TextToSpeech(applicationContext, this)
                } catch (_: Throwable) {
                    cleanupAndStop()
                }
            }
        }, 1800L)

        return START_NOT_STICKY
    }

    override fun onInit(status: Int) {
        if (status != TextToSpeech.SUCCESS) {
            cleanupAndStop()
            return
        }

        val engine = tts ?: run {
            cleanupAndStop()
            return
        }

        try {
            val locale = resolveLocale(languageCode)
            val availability = engine.isLanguageAvailable(locale)
            if (availability >= TextToSpeech.LANG_AVAILABLE) {
                engine.language = locale
            } else if (languageCode.startsWith("hi", ignoreCase = true)) {
                val hiFallback = Locale("hi", "IN")
                if (engine.isLanguageAvailable(hiFallback) >= TextToSpeech.LANG_AVAILABLE) {
                    engine.language = hiFallback
                } else {
                    engine.language = Locale.US
                }
            } else {
                engine.language = Locale.US
            }

            // Android TextToSpeech native rate (1.0 = normal, FlutterTts maps 0.5 -> ~1.0)
            val androidRate = (speechRate * 2.0f).coerceIn(0.5f, 1.8f)
            engine.setSpeechRate(androidRate)
            engine.setPitch(1.0f)

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                engine.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ASSISTANT)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
            }

            requestAudioFocus()

            val utteranceId = "voice_reminder_${System.currentTimeMillis()}"
            engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String?) {}
                override fun onDone(id: String?) {
                    handler.post { cleanupAndStop() }
                }

                @Deprecated("Deprecated in Java")
                override fun onError(id: String?) {
                    handler.post { cleanupAndStop() }
                }

                override fun onError(id: String?, errorCode: Int) {
                    handler.post { cleanupAndStop() }
                }
            })

            val params = Bundle().apply {
                putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, volume)
            }
            engine.speak(pendingText, TextToSpeech.QUEUE_FLUSH, params, utteranceId)
        } catch (_: Throwable) {
            cleanupAndStop()
        }
    }

    private fun resolveLocale(code: String): Locale {
        val parts = code.split('-', '_')
        return when {
            parts.size >= 2 -> Locale(parts[0], parts[1])
            parts.isNotEmpty() -> Locale(parts[0])
            else -> Locale.US
        }
    }

    private fun requestAudioFocus() {
        audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val am = audioManager ?: return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANT)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                    .setAudioAttributes(attrs)
                    .build()
                focusRequest = req
                am.requestAudioFocus(req)
            } else {
                @Suppress("DEPRECATION")
                am.requestAudioFocus(
                    null,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
                )
            }
        } catch (_: Exception) {
        }
    }

    private fun abandonAudioFocus() {
        val am = audioManager ?: return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                focusRequest?.let { am.abandonAudioFocusRequest(it) }
            } else {
                @Suppress("DEPRECATION")
                am.abandonAudioFocus(null)
            }
        } catch (_: Exception) {
        }
    }

    private fun acquireShortWakeLock() {
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "SpecialReminder::VoiceTtsWakeLock"
            ).apply {
                setReferenceCounted(false)
                acquire(30_000L)
            }
        } catch (_: Exception) {
        }
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Active while reading a scheduled reminder aloud"
                setSound(null, null)
                enableVibration(false)
            }
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val stopIntent = Intent(applicationContext, VoicePlaybackService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPi = PendingIntent.getService(
            applicationContext,
            101,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val openIntent = Intent(applicationContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPi = PendingIntent.getActivity(
            applicationContext,
            102,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle("Special Remainder Assistant")
            .setContentText("Announcing your reminder aloud...")
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(openPi)
            .addAction(0, "Stop", stopPi)
            .setOngoing(true)
            .build()
    }

    private fun cleanupAndStop() {
        handler.removeCallbacksAndMessages(null)
        try {
            tts?.stop()
            tts?.shutdown()
        } catch (_: Exception) {
        }
        tts = null
        abandonAudioFocus()
        try {
            wakeLock?.let { if (it.isHeld) it.release() }
        } catch (_: Exception) {
        }
        wakeLock = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        try {
            tts?.stop()
            tts?.shutdown()
        } catch (_: Exception) {
        }
        abandonAudioFocus()
        try {
            wakeLock?.let { if (it.isHeld) it.release() }
        } catch (_: Exception) {
        }
        super.onDestroy()
    }
}
