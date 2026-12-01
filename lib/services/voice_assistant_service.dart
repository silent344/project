import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/voice_settings.dart';
import 'voice_script_generator.dart';

class VoiceAssistantService {
  static final VoiceAssistantService _instance =
      VoiceAssistantService._internal();
  factory VoiceAssistantService() => _instance;
  VoiceAssistantService._internal();

  static const MethodChannel _channel =
      MethodChannel('com.example.dob_app/voice_assistant');
  static const String _spokenKeyPrefix = 'voice_spoken_ts_';

  final FlutterTts _tts = FlutterTts();
  bool _isInitialized = false;
  bool _ttsAvailable = true;
  bool _isSpeaking = false;

  VoiceReminderSettings _settings = const VoiceReminderSettings();
  final Map<String, DateTime> _recentlySpoken = {};

  VoiceReminderSettings get currentSettings => _settings;
  bool get isTtsAvailable => _ttsAvailable;
  bool get isSpeaking => _isSpeaking;

  Future<void> initialize([VoiceReminderSettings? initialSettings]) async {
    if (initialSettings != null) {
      _settings = initialSettings;
    }
    if (_isInitialized) return;

    try {
      await _tts.awaitSpeakCompletion(true);

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          await _tts.setSharedInstance(true);
          await _tts.setIosAudioCategory(
            IosTextToSpeechAudioCategory.playback,
            [
              IosTextToSpeechAudioCategoryOptions.duckOthers,
              IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            ],
            IosTextToSpeechAudioMode.voicePrompt,
          );
        } catch (_) {}
      }

      _tts.setStartHandler(() {
        _isSpeaking = true;
      });
      _tts.setCompletionHandler(() {
        _isSpeaking = false;
      });
      _tts.setCancelHandler(() {
        _isSpeaking = false;
      });
      _tts.setErrorHandler((msg) {
        _isSpeaking = false;
        debugPrint('TTS error: $msg');
      });

      await _applySettings(_settings);
      _isInitialized = true;
    } catch (e) {
      debugPrint('VoiceAssistantService init fallback: $e');
      _ttsAvailable = false;
      _isInitialized = true;
    }
  }

  void updateCachedSettings(VoiceReminderSettings settings) {
    _settings = settings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _channel
          .invokeMethod('saveVoiceSettings', settings.toJson())
          .catchError((_) {});
    }
  }

  Future<void> _applySettings(VoiceReminderSettings settings) async {
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final engines = await _tts.getEngines;
        if (engines is List && engines.isEmpty) {
          _ttsAvailable = false;
          return;
        }
      }

      await _setLanguageWithFallback(settings.languageCode);
      await _tts.setSpeechRate(settings.speechRate);
      await _tts.setVolume(settings.volume);
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('Error applying TTS settings: $e');
    }
  }

  Future<void> _setLanguageWithFallback(String requested) async {
    final candidates = <String>[requested];
    if (requested.toLowerCase().startsWith('hi')) {
      candidates.addAll(['hi-IN', 'hi', 'en-IN', 'en-US']);
    } else {
      candidates.addAll(['en-IN', 'en-US', 'en-GB', 'en']);
    }

    for (final lang in candidates) {
      try {
        final available = await _tts.isLanguageAvailable(lang);
        if (available == 1 || available == true) {
          await _tts.setLanguage(lang);
          return;
        }
      } catch (_) {}
    }

    try {
      await _tts.setLanguage(requested);
    } catch (_) {}
  }

  Future<List<String>> getAvailableLanguages() async {
    try {
      if (!_isInitialized) await initialize();
      final raw = await _tts.getLanguages;
      if (raw is List) {
        final langs = raw
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        return langs;
      }
    } catch (e) {
      debugPrint('getAvailableLanguages error: $e');
    }
    return const ['en-IN', 'en-US', 'en-GB', 'hi-IN'];
  }

  Future<bool> isLanguageSupported(String languageCode) async {
    try {
      if (!_isInitialized) await initialize();
      final res = await _tts.isLanguageAvailable(languageCode);
      if (res == 1 || res == true) return true;
      // Check prefix match (e.g. hi_IN or hi)
      final prefix = languageCode.split(RegExp('[-_]')).first;
      final resPrefix = await _tts.isLanguageAvailable(prefix);
      return resPrefix == 1 || resPrefix == true;
    } catch (_) {
      return true;
    }
  }

  /// Checks both in-memory cache, SharedPreferences, and Android native store
  /// to guarantee no duplicate spoken announcements within 90 seconds.
  Future<bool> _wasRecentlySpoken(String dedupeKey) async {
    final now = DateTime.now();
    final memTime = _recentlySpoken[dedupeKey];
    if (memTime != null && now.difference(memTime).inSeconds < 90) {
      return true;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final storedMs = prefs.getInt('$_spokenKeyPrefix$dedupeKey');
      if (storedMs != null) {
        final storedTime = DateTime.fromMillisecondsSinceEpoch(storedMs);
        if (now.difference(storedTime).inSeconds < 90) {
          return true;
        }
      }
    } catch (_) {}

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final nativeSpoken = await _channel.invokeMethod<bool>(
          'wasTriggerRecentlySpoken',
          {'dedupeKey': dedupeKey},
        );
        if (nativeSpoken == true) return true;
      } catch (_) {}
    }

    return false;
  }

  Future<void> _markSpoken(String dedupeKey) async {
    final now = DateTime.now();
    _recentlySpoken[dedupeKey] = now;
    _recentlySpoken.removeWhere((_, dt) => now.difference(dt).inMinutes > 10);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        '$_spokenKeyPrefix$dedupeKey',
        now.millisecondsSinceEpoch,
      );
    } catch (_) {}

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod('markTriggerSpoken', {
        'dedupeKey': dedupeKey,
      }).catchError((_) {});
    }
  }

  /// Speaks [text] aloud using TTS.
  /// Respects [dedupeKey] if provided so foreground and background never double-speak.
  Future<bool> speakAnnouncement(
    String text, {
    VoiceReminderSettings? settings,
    String? dedupeKey,
    Duration initialDelay = Duration.zero,
    bool force = false,
  }) async {
    final effective = settings ?? _settings;
    if (!force && !effective.enabled) return false;
    if (text.trim().isEmpty) return false;

    if (dedupeKey != null && dedupeKey.isNotEmpty && !force) {
      final alreadySpoken = await _wasRecentlySpoken(dedupeKey);
      if (alreadySpoken) {
        debugPrint('Skipping duplicate voice announcement for [$dedupeKey]');
        return false;
      }
      await _markSpoken(dedupeKey);
    }

    if (initialDelay > Duration.zero) {
      await Future.delayed(initialDelay);
    }

    try {
      if (!_isInitialized) {
        await initialize(effective);
      }

      if (!_ttsAvailable) return false;

      await _tts.stop();
      await _applySettings(effective);
      final result = await _tts.speak(text.trim());
      return result == 1 || result == true;
    } catch (e) {
      debugPrint('Voice announcement speak error: $e');
      return false;
    }
  }

  Future<bool> previewSample(VoiceReminderSettings settings) async {
    final sample = VoiceScriptGenerator.sampleAnnouncement(settings.languageCode);
    return speakAnnouncement(
      sample,
      settings: settings,
      force: true,
    );
  }

  Future<void> stop() async {
    try {
      _isSpeaking = false;
      await _tts.stop();
    } catch (_) {}
  }

  /// Syncs scheduled voice alarms to native Android AlarmManager + BootReceiver store.
  Future<void> syncNativeVoiceAlarms(
    List<Map<String, dynamic>> alarms,
    VoiceReminderSettings settings,
  ) async {
    _settings = settings;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('syncVoiceAlarms', {
        'alarms': alarms,
        'settings': settings.toJson(),
      });
    } catch (e) {
      debugPrint('syncNativeVoiceAlarms note: $e');
    }
  }

  Future<void> scheduleNativeSnoozeVoiceAlarm({
    required int id,
    required int triggerAtEpochMs,
    required String speechText,
    required String occasionType,
    required int daysBefore,
    required String dedupeKey,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('scheduleSingleVoiceAlarm', {
        'id': id,
        'triggerAtEpochMs': triggerAtEpochMs,
        'speechText': speechText,
        'occasionType': occasionType,
        'daysBefore': daysBefore,
        'dedupeKey': dedupeKey,
      });
    } catch (e) {
      debugPrint('scheduleNativeSnoozeVoiceAlarm note: $e');
    }
  }

  Future<void> cancelAllNativeVoiceAlarms() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('cancelAllVoiceAlarms');
    } catch (e) {
      debugPrint('cancelAllNativeVoiceAlarms note: $e');
    }
  }

  Future<Map<String, dynamic>> getDiagnostics() async {
    if (kIsWeb) {
      return {
        'isAndroid': false,
        'ttsAvailable': _ttsAvailable,
        'batteryOptimizationIgnored': true,
        'exactAlarmAllowed': true,
      };
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'getDiagnostics',
        );
        return {
          'isAndroid': true,
          'ttsAvailable': _ttsAvailable,
          'batteryOptimizationIgnored':
              raw?['batteryOptimizationIgnored'] ?? false,
          'exactAlarmAllowed': raw?['exactAlarmAllowed'] ?? true,
        };
      } catch (_) {}
    }

    return {
      'isAndroid': false,
      'ttsAvailable': _ttsAvailable,
      'batteryOptimizationIgnored': true,
      'exactAlarmAllowed': true,
    };
  }

  Future<void> openBatteryOptimizationSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('openBatteryOptimizationSettings');
    } catch (_) {}
  }
}
