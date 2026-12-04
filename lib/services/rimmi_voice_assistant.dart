import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../controllers/family_controller.dart';
import 'rimmi_command_processor.dart';
import 'voice_assistant_service.dart';

class RimmiTurn {
  final String userText;
  final RimmiCommandExecution execution;
  final DateTime timestamp;

  RimmiTurn({
    required this.userText,
    required this.execution,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Coordinates microphone speech-to-text, "Hey Rimmi" wake-word loops,
/// command execution against [FamilyController], and spoken TTS answers.
class RimmiVoiceAssistant extends ChangeNotifier {
  static final RimmiVoiceAssistant _instance = RimmiVoiceAssistant._internal();
  factory RimmiVoiceAssistant() => _instance;
  RimmiVoiceAssistant._internal();

  static const MethodChannel _nativeChannel =
      MethodChannel('com.example.dob_app/voice_assistant');

  final SpeechToText _speech = SpeechToText();
  final RimmiCommandProcessor _processor = const RimmiCommandProcessor();
  final List<RimmiTurn> _history = [];

  FamilyController? _controller;
  Timer? _restartTimer;

  bool _nativeChannelBound = false;
  bool _syncedStartupPrefs = false;
  bool _speechInitialized = false;
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _handsFreeMode = false;
  bool _backgroundWakeEnabled = false;
  bool _isAppForeground = true;
  bool _awaitingFollowUp = false;
  bool _singleTurnDirect = false;
  bool _isSpeakingReply = false;

  String? _activeChecklistId;
  String? _lastReferencedItemId;
  String _liveTranscript = '';
  String? _statusMessage;
  String? _errorMessage;

  List<RimmiTurn> get history => List.unmodifiable(_history);
  bool get isSpeechAvailable => _speechAvailable;
  bool get isListening => _isListening;
  bool get handsFreeMode => _handsFreeMode;
  bool get backgroundWakeEnabled => _backgroundWakeEnabled;
  bool get isBackgroundWakeSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get awaitingFollowUp => _awaitingFollowUp;
  bool get isSpeakingReply => _isSpeakingReply;
  String? get activeChecklistId => _activeChecklistId;
  String get liveTranscript => _liveTranscript;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;

  void attachController(FamilyController controller) {
    _controller = controller;
    _bindNativeChannelOnce();

    if (!_syncedStartupPrefs) {
      _syncedStartupPrefs = true;
      final settings = controller.voiceSettings;
      _backgroundWakeEnabled = settings.rimmiBackgroundWakeEnabled;

      if (settings.rimmiHandsFreeEnabled && !_handsFreeMode) {
        unawaited(setHandsFreeMode(true, persist: false));
      }
      if (isBackgroundWakeSupported && settings.rimmiBackgroundWakeEnabled) {
        unawaited(_syncNativeBackgroundPreference(true));
      }
    }
  }

  void _bindNativeChannelOnce() {
    if (_nativeChannelBound || kIsWeb) return;
    _nativeChannelBound = true;
    _nativeChannel.setMethodCallHandler((call) async {
      if (call.method == 'onNativeRimmiTranscript') {
        final words = call.arguments?.toString().trim() ?? '';
        if (words.isNotEmpty) {
          await _processAndRespond(
            words,
            requireWakeWord: false,
            speakReply: true,
            fromNativeBackground: true,
          );
        }
      } else if (call.method == 'onNativeRimmiStopped') {
        _backgroundWakeEnabled = false;
        final controller = _controller;
        if (controller != null &&
            controller.voiceSettings.rimmiBackgroundWakeEnabled) {
          unawaited(
            controller.updateVoiceSettings(
              controller.voiceSettings.copyWith(
                rimmiBackgroundWakeEnabled: false,
              ),
            ),
          );
        }
        _notifySafe();
      }
    });
  }

  void handleAppLifecycleChanged(bool isForeground) {
    _isAppForeground = isForeground;
    if (!isForeground) {
      _restartTimer?.cancel();
      unawaited(_stopListeningQuietly());
      _notifySafe();
    } else if (_handsFreeMode && !_isSpeakingReply) {
      _scheduleWakeRestartIfNeeded(delayMs: 350);
    }
  }

  Future<bool> ensureInitialized() async {
    if (_speechInitialized && _speechAvailable) return true;
    try {
      _speechAvailable = await _speech.initialize(
        onStatus: _handleSpeechStatus,
        onError: _handleSpeechError,
      );
      _speechInitialized = true;
      if (!_speechAvailable) {
        _errorMessage =
            'Microphone speech recognition is unavailable in this browser or permission was denied.';
      } else {
        _errorMessage = null;
      }
    } catch (e) {
      _speechAvailable = false;
      _speechInitialized = true;
      final raw = e.toString().toLowerCase();
      _errorMessage = raw.contains('missingpluginexception')
          ? 'Browser voice plugin is not active — please hard-refresh or type your command below.'
          : 'Microphone unavailable: $e';
    }
    _notifySafe();
    return _speechAvailable;
  }

  /// Starts a single "Ask Rimmi" mic turn (wake word optional).
  Future<void> startPushToTalk() async {
    _restartTimer?.cancel();
    _errorMessage = null;
    if (_isSpeakingReply) {
      await VoiceAssistantService().stop();
      _isSpeakingReply = false;
    }

    final ready = await ensureInitialized();
    if (!ready) return;

    if (_speech.isListening) {
      await _speech.stop();
    }

    _singleTurnDirect = true;
    _awaitingFollowUp = false;
    _liveTranscript = '';
    _statusMessage = 'Listening... Speak your command';
    _notifySafe();

    await _beginListenSession(
      listenFor: const Duration(seconds: 25),
      pauseFor: const Duration(seconds: 3),
    );
  }

  /// Enables or disables continuous in-app "Hey Rimmi" hands-free listening.
  Future<void> setHandsFreeMode(
    bool enabled, {
    bool persist = true,
  }) async {
    if (_handsFreeMode == enabled) return;
    _handsFreeMode = enabled;
    _restartTimer?.cancel();
    _errorMessage = null;

    if (!enabled) {
      _awaitingFollowUp = false;
      _singleTurnDirect = false;
      _statusMessage = null;
      await _stopListeningQuietly();
      if (persist) {
        await _persistToggle(handsFree: false);
      }
      _notifySafe();
      return;
    }

    final ready = await ensureInitialized();
    if (!ready) {
      _handsFreeMode = false;
      if (persist) {
        await _persistToggle(handsFree: false);
      }
      _notifySafe();
      return;
    }

    if (persist) {
      await _persistToggle(handsFree: true);
    }
    _statusMessage = 'Say "Hey Rimmi" followed by your request...';
    _notifySafe();
    if (_isAppForeground) {
      await _beginListenSession(
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
      );
    }
  }

  /// Enables or disables Android background Foreground Mic wake listening
  /// when the app is minimized or the phone is resting nearby.
  Future<bool> setBackgroundWakeEnabled(bool enabled) async {
    if (!isBackgroundWakeSupported) {
      _backgroundWakeEnabled = false;
      _notifySafe();
      return false;
    }

    if (enabled) {
      final ready = await ensureInitialized();
      if (!ready) {
        _backgroundWakeEnabled = false;
        _notifySafe();
        return false;
      }
    }

    final started = await _syncNativeBackgroundPreference(enabled);
    _backgroundWakeEnabled = enabled && started;
    await _persistToggle(backgroundWake: _backgroundWakeEnabled);
    if (_backgroundWakeEnabled && !_handsFreeMode) {
      await setHandsFreeMode(true);
    }
    _notifySafe();
    return _backgroundWakeEnabled;
  }

  Future<bool> _syncNativeBackgroundPreference(bool enabled) async {
    if (!isBackgroundWakeSupported) return false;
    try {
      final res = await _nativeChannel.invokeMethod<dynamic>(
        'setRimmiBackgroundWake',
        {'enabled': enabled},
      );
      if (res is Map) {
        final hasPerm = res['hasPermission'] as bool? ?? true;
        if (!hasPerm && enabled) {
          _errorMessage =
              'Grant Microphone permission to enable background Hey Rimmi listening.';
          return false;
        }
        return (res['started'] as bool? ?? false) || !enabled;
      }
      return enabled;
    } catch (_) {
      return false;
    }
  }

  Future<void> _persistToggle({
    bool? handsFree,
    bool? backgroundWake,
  }) async {
    final controller = _controller;
    if (controller == null) return;
    final current = controller.voiceSettings;
    final updated = current.copyWith(
      rimmiHandsFreeEnabled: handsFree ?? current.rimmiHandsFreeEnabled,
      rimmiBackgroundWakeEnabled:
          backgroundWake ?? current.rimmiBackgroundWakeEnabled,
    );
    if (updated.rimmiHandsFreeEnabled != current.rimmiHandsFreeEnabled ||
        updated.rimmiBackgroundWakeEnabled !=
            current.rimmiBackgroundWakeEnabled) {
      await controller.updateVoiceSettings(updated);
    }
  }

  Future<void> stopAllListening() async {
    _handsFreeMode = false;
    _awaitingFollowUp = false;
    _singleTurnDirect = false;
    _restartTimer?.cancel();
    await _stopListeningQuietly();
    await _persistToggle(handsFree: false);
    _statusMessage = null;
    _notifySafe();
  }

  /// Executes a typed or simulated voice command directly.
  Future<RimmiCommandExecution?> runTextCommand(
    String rawText, {
    bool speakReply = true,
  }) async {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return null;

    await _stopListeningQuietly();
    return _processAndRespond(
      trimmed,
      requireWakeWord: false,
      speakReply: speakReply,
    );
  }

  void clearHistory() {
    _history.clear();
    _notifySafe();
  }

  Future<void> _beginListenSession({
    required Duration listenFor,
    required Duration pauseFor,
  }) async {
    if (!_speechAvailable || _isSpeakingReply) return;
    try {
      final locale = _preferredLocaleId();
      await _speech.listen(
        onResult: _handleSpeechResult,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
          listenFor: listenFor,
          pauseFor: pauseFor,
          localeId: locale,
        ),
      );
      _isListening = true;
      _notifySafe();
    } catch (e) {
      _isListening = false;
      _errorMessage = 'Could not start microphone: $e';
      _notifySafe();
    }
  }

  String _preferredLocaleId() {
    final lang = _controller?.voiceSettings.languageCode ?? 'en-IN';
    return lang.replaceAll('-', '_');
  }

  Future<void> _stopListeningQuietly() async {
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {}
    _isListening = false;
  }

  void _handleSpeechStatus(String status) {
    final lower = status.toLowerCase();
    if (lower == 'listening') {
      _isListening = true;
      _notifySafe();
      return;
    }

    if (lower == 'done' || lower == 'notlistening') {
      _isListening = false;
      if (!_isSpeakingReply && _singleTurnDirect) {
        _singleTurnDirect = false;
        if (_liveTranscript.trim().isEmpty) {
          _statusMessage = 'Tap the mic to speak to Rimmi';
        }
      }
      _scheduleWakeRestartIfNeeded();
      _notifySafe();
    }
  }

  void _handleSpeechError(SpeechRecognitionError error) {
    _isListening = false;
    final msg = error.errorMsg.toLowerCase();
    final isHarmlessTimeout = msg.contains('timeout') ||
        msg.contains('no_match') ||
        msg.contains('busy');

    if (msg.contains('permission')) {
      _errorMessage =
          'Microphone permission is required for Rimmi voice commands.';
      _handsFreeMode = false;
      _singleTurnDirect = false;
      _notifySafe();
      return;
    }

    if (!isHarmlessTimeout) {
      _errorMessage = 'Voice input issue: ${error.errorMsg}';
    } else if (_singleTurnDirect && _liveTranscript.trim().isEmpty) {
      _statusMessage = 'Did not hear anything. Tap mic to try again.';
    }

    _singleTurnDirect = false;
    _scheduleWakeRestartIfNeeded(delayMs: isHarmlessTimeout ? 450 : 900);
    _notifySafe();
  }

  void _handleSpeechResult(SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();
    if (words.isNotEmpty) {
      _liveTranscript = words;
      _notifySafe();
    }

    if (!result.finalResult) return;

    _isListening = false;
    final requireWake =
        _handsFreeMode && !_awaitingFollowUp && !_singleTurnDirect;
    _singleTurnDirect = false;

    if (words.isEmpty) {
      _scheduleWakeRestartIfNeeded();
      return;
    }

    unawaited(
      _processAndRespond(
        words,
        requireWakeWord: requireWake,
        speakReply: true,
      ),
    );
  }

  Future<RimmiCommandExecution?> _processAndRespond(
    String words, {
    required bool requireWakeWord,
    required bool speakReply,
    bool fromNativeBackground = false,
  }) async {
    final controller = _controller;
    final currentNotes = controller?.allNotes ?? const [];

    final execution = _processor.processRawTranscript(
      words,
      currentNotes,
      requireWakeWord: requireWakeWord,
      activeChecklistId: _activeChecklistId,
      lastReferencedItemId: _lastReferencedItemId,
    );

    if (execution == null) {
      // Heard background speech without "Hey Rimmi" while in wake mode.
      _statusMessage = 'Listening for "Hey Rimmi"...';
      if (!fromNativeBackground) {
        _scheduleWakeRestartIfNeeded(delayMs: 350);
      }
      _notifySafe();
      return null;
    }

    final refNote =
        execution.updatedNote ?? execution.createdNote ?? execution.referencedNote;
    if (refNote != null && refNote.isChecklist) {
      _activeChecklistId = refNote.id;
    }
    if (execution.nextItem != null) {
      _lastReferencedItemId = execution.nextItem!.id;
    } else if (execution.matchedItem != null && !execution.matchedItem!.isDone) {
      _lastReferencedItemId = execution.matchedItem!.id;
    } else {
      _lastReferencedItemId = null;
    }

    if (execution.intent == RimmiIntentType.wakeOnly) {
      _awaitingFollowUp = true;
    } else {
      _awaitingFollowUp = false;
    }

    if (execution.didMutate && controller != null) {
      if (execution.createdNote != null) {
        await controller.addNote(execution.createdNote!);
      } else if (execution.updatedNote != null) {
        await controller.updateNote(execution.updatedNote!);
      }
    }

    _history.insert(0, RimmiTurn(userText: words, execution: execution));
    if (_history.length > 20) {
      _history.removeRange(20, _history.length);
    }

    _statusMessage = execution.spokenReply;
    _errorMessage = null;
    _notifySafe();

    if (speakReply) {
      await _speakReplySafely(execution.spokenReply);
    }

    if (fromNativeBackground) {
      if (isBackgroundWakeSupported) {
        _nativeChannel.invokeMethod('resumeNativeWakeListening').catchError((_) {});
      }
      return execution;
    }

    if (_awaitingFollowUp && (_handsFreeMode || _speechAvailable) && _isAppForeground) {
      _statusMessage = 'Listening for your command...';
      _notifySafe();
      await _beginListenSession(
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 3),
      );
    } else {
      _scheduleWakeRestartIfNeeded(delayMs: 350);
    }

    return execution;
  }

  Future<void> _speakReplySafely(String text) async {
    _restartTimer?.cancel();
    await _stopListeningQuietly();
    _isSpeakingReply = true;
    _notifySafe();

    try {
      final settings =
          _controller?.voiceSettings ?? VoiceAssistantService().currentSettings;
      await VoiceAssistantService().speakAnnouncement(
        text,
        settings: settings,
        force: true,
      );
    } finally {
      _isSpeakingReply = false;
      _notifySafe();
    }
  }

  void _scheduleWakeRestartIfNeeded({int delayMs = 450}) {
    if (!_handsFreeMode ||
        !_isAppForeground ||
        _isSpeakingReply ||
        _isListening) {
      return;
    }
    _restartTimer?.cancel();
    _restartTimer = Timer(Duration(milliseconds: delayMs), () {
      if (_handsFreeMode &&
          _isAppForeground &&
          !_isSpeakingReply &&
          !_isListening) {
        unawaited(
          _beginListenSession(
            listenFor: const Duration(seconds: 30),
            pauseFor: const Duration(seconds: 3),
          ),
        );
      }
    });
  }

  void resetConversationContext() {
    _activeChecklistId = null;
    _lastReferencedItemId = null;
  }

  void _notifySafe() {
    notifyListeners();
  }
}
