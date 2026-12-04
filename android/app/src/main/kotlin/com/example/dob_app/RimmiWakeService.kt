package com.example.dob_app

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import java.util.Locale

/**
 * Foreground microphone service enabling hands-free "Hey Rimmi" detection
 * when the user minimizes the app or leaves the phone on a table/counter.
 * Pauses automatically while the app is in foreground so Flutter STT never collides.
 */
class RimmiWakeService : Service() {
    companion object {
        private const val CHANNEL_ID = "rimmi_wake_service_v1"
        private const val CHANNEL_NAME = "Hey Rimmi Hands-Free Listening"
        private const val FOREGROUND_ID = 948272

        const val ACTION_START = "com.example.dob_app.RIMMI_WAKE_START"
        const val ACTION_STOP = "com.example.dob_app.RIMMI_WAKE_STOP"
        const val ACTION_PAUSE = "com.example.dob_app.RIMMI_WAKE_PAUSE"
        const val ACTION_RESUME = "com.example.dob_app.RIMMI_WAKE_RESUME"

        @Volatile
        var isServiceRunning: Boolean = false
            private set

        @Volatile
        var transcriptCallback: ((String) -> Unit)? = null

        @Volatile
        var stopCallback: (() -> Unit)? = null

        private val wakeRegex = Regex(
            """\b(?:(?:hey|yeh|ye|ok|okay|hi|hello)\s+)?(?:rimmi|rimi|remmi|remy|reema|rummy|rimmy)\b""",
            RegexOption.IGNORE_CASE
        )

        fun hasMicPermission(context: Context): Boolean {
            return ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.RECORD_AUDIO
            ) == PackageManager.PERMISSION_GRANTED
        }

        fun sendAction(context: Context, action: String) {
            if (action == ACTION_START && !hasMicPermission(context)) {
                return
            }
            val intent = Intent(context, RimmiWakeService::class.java).apply {
                this.action = action
            }
            if (action == ACTION_START && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                ContextCompat.startForegroundService(context, intent)
            } else {
                context.startService(intent)
            }
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var recognizer: SpeechRecognizer? = null
    private var paused = false
    private var pausedForReply = false
    private var awaitingFollowUp = false
    private var listeningNow = false

    private val restartRunnable = Runnable {
        if (isServiceRunning && !paused && !pausedForReply && !listeningNow) {
            startRecognizingOnMain()
        }
    }

    private val safetyReplyResumeRunnable = Runnable {
        if (pausedForReply && isServiceRunning) {
            pausedForReply = false
            scheduleRestart(500L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                isServiceRunning = false
                stopCallback?.invoke()
                shutdownService()
                return START_NOT_STICKY
            }

            ACTION_PAUSE -> {
                paused = true
                handler.removeCallbacks(restartRunnable)
                stopRecognizerOnMain()
                return START_STICKY
            }

            ACTION_RESUME -> {
                paused = false
                pausedForReply = false
                handler.removeCallbacks(safetyReplyResumeRunnable)
                if (isServiceRunning && !VoiceAlarmStore.isAppForeground(applicationContext)) {
                    scheduleRestart(350L)
                }
                return START_STICKY
            }
        }

        if (!hasMicPermission(applicationContext)) {
            stopSelf()
            return START_NOT_STICKY
        }

        ensureChannel()
        val notification = buildNotification()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                startForeground(
                    FOREGROUND_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE or
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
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

        isServiceRunning = true
        paused = VoiceAlarmStore.isAppForeground(applicationContext)
        pausedForReply = false

        if (!paused) {
            scheduleRestart(400L)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        isServiceRunning = false
        handler.removeCallbacksAndMessages(null)
        stopRecognizerOnMain()
        super.onDestroy()
    }

    private fun scheduleRestart(delayMs: Long) {
        handler.removeCallbacks(restartRunnable)
        handler.postDelayed(restartRunnable, delayMs)
    }

    private fun startRecognizingOnMain() {
        if (!isServiceRunning || paused || pausedForReply || listeningNow) return
        if (!hasMicPermission(applicationContext) || !SpeechRecognizer.isRecognitionAvailable(applicationContext)) {
            shutdownService()
            return
        }

        try {
            if (recognizer == null) {
                recognizer = SpeechRecognizer.createSpeechRecognizer(applicationContext).apply {
                    setRecognitionListener(createListener())
                }
            }

            val lang = VoiceAlarmStore.loadSettings(applicationContext).languageCode
            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(
                    RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                    RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                )
                putExtra(
                    RecognizerIntent.EXTRA_LANGUAGE,
                    lang.ifBlank { Locale.getDefault().toLanguageTag() }
                )
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, false)
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
                putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 2200L)
            }

            listeningNow = true
            recognizer?.startListening(intent)
        } catch (_: Throwable) {
            listeningNow = false
            scheduleRestart(1500L)
        }
    }

    private fun stopRecognizerOnMain() {
        listeningNow = false
        try {
            recognizer?.stopListening()
            recognizer?.cancel()
            recognizer?.destroy()
        } catch (_: Throwable) {
        }
        recognizer = null
    }

    private fun createListener(): RecognitionListener {
        return object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) {
                listeningNow = true
            }

            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(rmsdB: Float) {}
            override fun onBufferReceived(buffer: ByteArray?) {}

            override fun onEndOfSpeech() {
                listeningNow = false
            }

            override fun onError(error: Int) {
                listeningNow = false
                if (!isServiceRunning || paused || pausedForReply) return

                if (error == SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS) {
                    shutdownService()
                    return
                }

                val delay = when (error) {
                    SpeechRecognizer.ERROR_NO_MATCH,
                    SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> 450L
                    SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> 1100L
                    else -> 1600L
                }
                if (error == SpeechRecognizer.ERROR_RECOGNIZER_BUSY) {
                    stopRecognizerOnMain()
                }
                scheduleRestart(delay)
            }

            override fun onResults(results: Bundle?) {
                listeningNow = false
                val spoken = results
                    ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    ?.firstOrNull()
                    ?.trim()
                    ?: ""

                if (spoken.isEmpty()) {
                    scheduleRestart(450L)
                    return
                }

                val hasWake = wakeRegex.containsMatchIn(spoken)
                if (!hasWake && !awaitingFollowUp) {
                    scheduleRestart(350L)
                    return
                }

                // If wake phrase was just "Hey Rimmi", keep follow-up open next turn
                val cleanedRemainder = wakeRegex.replace(spoken, "").trim()
                awaitingFollowUp = hasWake && cleanedRemainder.isEmpty()

                pausedForReply = true
                handler.removeCallbacks(safetyReplyResumeRunnable)
                handler.postDelayed(safetyReplyResumeRunnable, 12_000L)

                val callback = transcriptCallback
                if (callback != null) {
                    callback.invoke(if (awaitingFollowUp) spoken else spoken)
                } else {
                    pausedForReply = false
                    scheduleRestart(800L)
                }
            }

            override fun onPartialResults(partialResults: Bundle?) {}
            override fun onEvent(eventType: Int, params: Bundle?) {}
        }
    }

    private fun shutdownService() {
        handler.removeCallbacksAndMessages(null)
        stopRecognizerOnMain()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            val existing = nm?.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Hands-free Hey Rimmi wake listening for checklists"
                    setSound(null, null)
                }
                nm?.createNotificationChannel(channel)
            }
        }
    }

    private fun buildNotification(): Notification {
        val openIntent = Intent(applicationContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPending = PendingIntent.getActivity(
            this,
            2,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(this, RimmiWakeService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getService(
            this,
            3,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentTitle("Hey Rimmi Active")
            .setContentText("Say \"Hey Rimmi\" to update or check your checklists")
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .setSilent(true)
            .setContentIntent(openPending)
            .addAction(
                android.R.drawable.ic_media_pause,
                "Stop Rimmi",
                stopPending
            )
            .build()
    }
}
