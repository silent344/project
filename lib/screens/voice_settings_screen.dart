import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/voice_settings.dart';
import '../services/rimmi_voice_assistant.dart';
import '../services/voice_assistant_service.dart';
import '../services/voice_script_generator.dart';
import '../widgets/app_background.dart';
import '../widgets/family_scope.dart';
import '../widgets/rimmi_assistant_sheet.dart';

class VoiceReminderSettingsScreen extends StatefulWidget {
  final bool showBackButton;

  const VoiceReminderSettingsScreen({
    super.key,
    this.showBackButton = true,
  });

  @override
  State<VoiceReminderSettingsScreen> createState() =>
      _VoiceReminderSettingsScreenState();
}

class _VoiceReminderSettingsScreenState
    extends State<VoiceReminderSettingsScreen> {
  late VoiceReminderSettings _draft;
  bool _initialized = false;
  bool _isPreviewing = false;
  bool? _selectedLangSupported;
  Map<String, dynamic> _diagnostics = const {};

  static const List<({String code, String label, String flag})> _languages = [
    (code: 'en-IN', label: 'English (India)', flag: '🇮🇳'),
    (code: 'en-US', label: 'English (US)', flag: '🇺🇸'),
    (code: 'en-GB', label: 'English (UK)', flag: '🇬🇧'),
    (code: 'hi-IN', label: 'हिन्दी (Hindi)', flag: '🇮🇳'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _draft = FamilyScope.read(context).voiceSettings;
      _refreshStatus();
    }
  }

  Future<void> _refreshStatus() async {
    final voice = VoiceAssistantService();
    final supported = await voice.isLanguageSupported(_draft.languageCode);
    final diag = await voice.getDiagnostics();
    if (!mounted) return;
    setState(() {
      _selectedLangSupported = supported;
      _diagnostics = diag;
    });
  }

  Future<void> _updateDraft(VoiceReminderSettings updated) async {
    setState(() {
      _draft = updated;
    });
    await FamilyScope.read(context).updateVoiceSettings(updated);
  }

  Future<void> _previewVoice() async {
    final voice = VoiceAssistantService();
    if (_isPreviewing) {
      await voice.stop();
      if (mounted) setState(() => _isPreviewing = false);
      return;
    }

    setState(() => _isPreviewing = true);
    final ok = await voice.previewSample(_draft);
    if (!mounted) return;
    setState(() => _isPreviewing = false);

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not play sample voice. Check device Text-to-Speech engine or volume.',
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _rateLabel(double rate) {
    if (rate < 0.40) return 'Slow (${(rate * 2).toStringAsFixed(1)}x)';
    if (rate > 0.58) return 'Fast (${(rate * 2).toStringAsFixed(1)}x)';
    return 'Natural (${(rate * 2).toStringAsFixed(1)}x)';
  }

  @override
  void dispose() {
    VoiceAssistantService().stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sampleText =
        VoiceScriptGenerator.sampleAnnouncement(_draft.languageCode);
    final isAndroid = _diagnostics['isAndroid'] == true;
    final batteryIgnored = _diagnostics['batteryOptimizationIgnored'] == true;
    final ttsReady = _diagnostics['ttsAvailable'] != false;

    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        automaticallyImplyLeading: widget.showBackButton,
        leading: widget.showBackButton
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: Color(0xFF1E2238),
                ),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: const Text(
          'Voice Reminder Assistant',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E2238),
          ),
        ),
        centerTitle: widget.showBackButton,
      ),
      body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              // Rimmi Checklist & Notes Voice Assistant Card
              _buildCard(
                child: ListenableBuilder(
                  listenable: RimmiVoiceAssistant(),
                  builder: (context, _) {
                    final rimmi = RimmiVoiceAssistant();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFF6B6B),
                                    Color(0xFFFF8A80),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                rimmi.isListening
                                    ? Icons.graphic_eq_rounded
                                    : Icons.mic_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Rimmi Voice Commands',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E2238),
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Say "Hey Rimmi, I bought bananas, what\'s next?"',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => showRimmiAssistantSheet(
                                  context,
                                  autoStartListening: true,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF6B6B),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                icon: const Icon(Icons.mic_rounded, size: 18),
                                label: const Text(
                                  'Talk to Rimmi',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilterChip(
                              selected: rimmi.handsFreeMode,
                              label: Text(
                                rimmi.handsFreeMode
                                    ? 'Hey Rimmi On'
                                    : 'Hey Rimmi Off',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: rimmi.handsFreeMode
                                      ? Colors.white
                                      : const Color(0xFF1E2238),
                                ),
                              ),
                              selectedColor: const Color(0xFFFF6B6B),
                              backgroundColor: const Color(0xFFFFF0ED),
                              side: BorderSide.none,
                              showCheckmark: false,
                              onSelected: (val) {
                                rimmi.attachController(
                                  FamilyScope.read(context),
                                );
                                rimmi.setHandsFreeMode(val);
                              },
                            ),
                          ],
                        ),
                        if (rimmi.isBackgroundWakeSupported) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8F6),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Listen when app minimized (Phone Nearby)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1E2238),
                                    ),
                                  ),
                                ),
                                Switch(
                                  value: rimmi.backgroundWakeEnabled,
                                  activeTrackColor: const Color(0xFFFF6B6B),
                                  onChanged: (val) {
                                    rimmi.attachController(
                                      FamilyScope.read(context),
                                    );
                                    rimmi.setBackgroundWakeEnabled(val);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Master Toggle Card
              _buildCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF0ED),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.record_voice_over_rounded,
                            color: Color(0xFFFF6B6B),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Voice Announcements',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E2238),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Speak reminders naturally with occasion & name',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _draft.enabled,
                          activeTrackColor: const Color(0xFFFF6B6B),
                          onChanged: (val) =>
                              _updateDraft(_draft.copyWith(enabled: val)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Language, Rate, Volume & Preview Card
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Language & Voice',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E2238),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _languages.map((lang) {
                        final isSelected = _draft.languageCode == lang.code;
                        return ChoiceChip(
                          label: Text(
                            '${lang.flag} ${lang.label}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF1E2238),
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: const Color(0xFFFF6B6B),
                          backgroundColor: const Color(0xFFF3F4F6),
                          side: BorderSide(
                            color: isSelected
                                ? const Color(0xFFFF6B6B)
                                : const Color(0xFFE5E7EB),
                          ),
                          onSelected: (sel) async {
                            if (sel) {
                              await _updateDraft(
                                _draft.copyWith(languageCode: lang.code),
                              );
                              await _refreshStatus();
                            }
                          },
                        );
                      }).toList(),
                    ),
                    if (_selectedLangSupported == false) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8E1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFFFB020).withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: Color(0xFFD97706),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'This language voice pack may need to be enabled in your phone TTS settings; fallback voice will be used if unavailable.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Speech Speed',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E2238),
                          ),
                        ),
                        Text(
                          _rateLabel(_draft.speechRate),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFF6B6B),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _draft.speechRate,
                      min: 0.25,
                      max: 0.85,
                      divisions: 12,
                      activeColor: const Color(0xFFFF6B6B),
                      onChanged: (val) =>
                          setState(() => _draft = _draft.copyWith(speechRate: val)),
                      onChangeEnd: (val) =>
                          _updateDraft(_draft.copyWith(speechRate: val)),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Voice Volume',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E2238),
                          ),
                        ),
                        Text(
                          '${(_draft.volume * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFF6B6B),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _draft.volume,
                      min: 0.1,
                      max: 1.0,
                      divisions: 9,
                      activeColor: const Color(0xFFFF6B6B),
                      onChanged: (val) =>
                          setState(() => _draft = _draft.copyWith(volume: val)),
                      onChangeEnd: (val) =>
                          _updateDraft(_draft.copyWith(volume: val)),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FD),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sample Announcement Preview:',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '"$sampleText"',
                            style: const TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              color: Color(0xFF1E2238),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
                        onPressed: _previewVoice,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B6B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          _isPreviewing
                              ? Icons.stop_rounded
                              : Icons.volume_up_rounded,
                        ),
                        label: Text(
                          _isPreviewing
                              ? 'Stop Sample'
                              : 'Preview Sample Announcement',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Occasion Filter Card
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Occasions to Announce',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E2238),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Choose which reminders trigger automatic speech',
                      style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                    ),
                    const SizedBox(height: 10),
                    _buildSwitchRow(
                      title: '🎂 Birthdays',
                      subtitle: 'Speak celebratory birthday reminders',
                      value: _draft.allowBirthdays,
                      enabled: _draft.enabled,
                      onChanged: (v) =>
                          _updateDraft(_draft.copyWith(allowBirthdays: v)),
                    ),
                    Divider(
                      height: 12,
                      color: const Color(0xFF1E2238).withValues(alpha: 0.08),
                    ),
                    _buildSwitchRow(
                      title: '💍 Anniversaries & Marriage Dates',
                      subtitle: 'Speak anniversary & wedding day reminders',
                      value: _draft.allowAnniversaries,
                      enabled: _draft.enabled,
                      onChanged: (v) =>
                          _updateDraft(_draft.copyWith(allowAnniversaries: v)),
                    ),
                    Divider(
                      height: 12,
                      color: const Color(0xFF1E2238).withValues(alpha: 0.08),
                    ),
                    _buildSwitchRow(
                      title: '⭐ Custom Special Dates',
                      subtitle: 'Speak custom milestones & saved dates',
                      value: _draft.allowSpecialDates,
                      enabled: _draft.enabled,
                      onChanged: (v) =>
                          _updateDraft(_draft.copyWith(allowSpecialDates: v)),
                    ),
                    Divider(
                      height: 12,
                      color: const Color(0xFF1E2238).withValues(alpha: 0.08),
                    ),
                    _buildSwitchRow(
                      title: '⏰ Upcoming Reminders (Day Before)',
                      subtitle: 'Announce "Tomorrow is ..." advance reminders',
                      value: _draft.allowUpcomingReminders,
                      enabled: _draft.enabled,
                      onChanged: (v) => _updateDraft(
                        _draft.copyWith(allowUpcomingReminders: v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Background & Lockscreen Playback Controls
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Background & Lock Screen',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E2238),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Subject to Android OS permissions & battery settings',
                      style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                    ),
                    const SizedBox(height: 10),
                    _buildSwitchRow(
                      title: 'Play When App Is in Background',
                      subtitle:
                          'Use scheduled background service when app is minimized or closed',
                      value: _draft.playWhenBackground,
                      enabled: _draft.enabled,
                      onChanged: (v) =>
                          _updateDraft(_draft.copyWith(playWhenBackground: v)),
                    ),
                    Divider(
                      height: 12,
                      color: const Color(0xFF1E2238).withValues(alpha: 0.08),
                    ),
                    _buildSwitchRow(
                      title: 'Play When Phone Is Locked',
                      subtitle:
                          'Allow speech on lock screen when permitted by device',
                      value: _draft.playWhenLocked,
                      enabled: _draft.enabled && _draft.playWhenBackground,
                      onChanged: (v) =>
                          _updateDraft(_draft.copyWith(playWhenLocked: v)),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FD),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF1E2238).withValues(alpha: 0.08),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                ttsReady
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.warning_amber_rounded,
                                size: 16,
                                color: ttsReady
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFD97706),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                ttsReady
                                    ? 'Device TTS Engine Ready'
                                    : 'No Device TTS Engine Detected',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E2238),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'If your phone restricts background speech due to Do Not Disturb or battery saver, the notification will still appear with a "Play Voice" button.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6B7280),
                              height: 1.35,
                            ),
                          ),
                          if (isAndroid && !batteryIgnored) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await VoiceAssistantService()
                                    .openBatteryOptimizationSettings();
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFFF6B6B),
                                side: BorderSide(
                                  color: const Color(0xFFFF6B6B)
                                      .withValues(alpha: 0.4),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(
                                Icons.battery_saver_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'Allow Unrestricted Battery (Optional)',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

    if (widget.showBackButton) {
      return AppBackground(child: scaffold);
    }
    return scaffold;
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E2238).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: enabled
                      ? const Color(0xFF1E2238)
                      : const Color(0xFF9CA3AF),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          activeTrackColor: const Color(0xFFFF6B6B),
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }
}
