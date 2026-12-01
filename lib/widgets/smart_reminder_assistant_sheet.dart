import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/family_member.dart';
import '../models/reminder_payload.dart';
import '../models/special_date.dart';
import '../screens/member_details_screen.dart';
import '../services/notification_service.dart';
import '../services/voice_assistant_service.dart';
import '../services/voice_script_generator.dart';
import '../utils/image_helper.dart';
import '../widgets/family_scope.dart';

class SmartReminderAssistantSheet extends StatefulWidget {
  final ReminderNotificationPayload payload;
  final bool openWishComposerInitially;

  const SmartReminderAssistantSheet({
    super.key,
    required this.payload,
    this.openWishComposerInitially = false,
  });

  static bool _isOpen = false;

  static Future<void> show(
    BuildContext context, {
    required ReminderNotificationPayload payload,
    bool openWishComposerInitially = false,
  }) async {
    if (_isOpen) return;
    _isOpen = true;
    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => SmartReminderAssistantSheet(
          payload: payload,
          openWishComposerInitially: openWishComposerInitially,
        ),
      );
    } finally {
      _isOpen = false;
    }
  }

  @override
  State<SmartReminderAssistantSheet> createState() =>
      _SmartReminderAssistantSheetState();
}

class _SmartReminderAssistantSheetState
    extends State<SmartReminderAssistantSheet> {
  bool _showWishComposer = false;
  bool _showSnoozeOptions = false;
  bool _isSpeaking = false;
  int _selectedWishIndex = 0;
  late TextEditingController _wishController;
  late List<WishTemplate> _templates;

  @override
  void initState() {
    super.initState();
    _showWishComposer = widget.openWishComposerInitially;
    _wishController = TextEditingController();
    _templates = const [];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_templates.isEmpty) {
      final controller = FamilyScope.read(context);
      final member = controller.getMemberById(widget.payload.memberId) ??
          FamilyMember(
            id: widget.payload.memberId,
            name: widget.payload.memberName.isNotEmpty
                ? widget.payload.memberName
                : 'Someone Special',
            relation: widget.payload.relation.isNotEmpty
                ? widget.payload.relation
                : 'Family',
          );
      final specialDate = member.specialDates
              .where((d) => d.id == widget.payload.specialDateId)
              .firstOrNull ??
          SpecialDate(
            id: widget.payload.specialDateId,
            title: widget.payload.occasionTitle,
            date: DateTime.now(),
            type: widget.payload.occasionType,
          );

      _templates = VoiceScriptGenerator.generatePersonalizedWishes(
        member: member,
        specialDate: specialDate,
        languageCode: controller.voiceSettings.languageCode,
        ageOrYears: widget.payload.ageOrYears,
      );
      if (_templates.isNotEmpty) {
        _wishController.text = _templates[0].message;
      }
    }
  }

  @override
  void dispose() {
    _wishController.dispose();
    VoiceAssistantService().stop();
    super.dispose();
  }

  String _primaryWishButtonLabel() {
    switch (widget.payload.occasionType) {
      case SpecialDateType.birthday:
        return 'Create a Birthday Message';
      case SpecialDateType.anniversary:
      case SpecialDateType.marriage:
        return 'Create an Anniversary Wish';
      case SpecialDateType.death:
        return 'Create a Tribute Note';
      case SpecialDateType.other:
        return 'Create a Special Wish';
    }
  }

  Future<void> _speakScript() async {
    final voice = VoiceAssistantService();
    if (_isSpeaking) {
      await voice.stop();
      if (mounted) setState(() => _isSpeaking = false);
      return;
    }

    setState(() => _isSpeaking = true);
    final script = widget.payload.voiceScript.isNotEmpty
        ? widget.payload.voiceScript
        : widget.payload.notifBody;
    await voice.speakAnnouncement(script, force: true);
    if (mounted) setState(() => _isSpeaking = false);
  }

  Future<void> _snoozeFor(Duration delay, String label) async {
    await NotificationService().snoozeReminder(widget.payload, delay);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('⏰ Reminder snoozed for $label'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmAndLaunchExternal({
    required String appLabel,
    required Uri uri,
  }) async {
    final text = _wishController.text.trim();
    if (text.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.send_rounded, color: Color(0xFFFF6B6B), size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Open $appLabel?',
                style: const TextStyle(fontSize: 17, color: Color(0xFF1E2238)),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'We never send messages automatically. Confirm to open $appLabel with this draft message:',
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FD),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                text,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E2238)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B6B),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Open $appLabel'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        await Clipboard.setData(ClipboardData(text: text));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$appLabel is unavailable. Message copied to clipboard instead!',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not launch app. Message copied to clipboard!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = FamilyScope.of(context);
    final member = controller.getMemberById(widget.payload.memberId);
    final imageProvider = member != null
        ? getProfileImageProvider(member.profileImagePath)
        : null;
    final keyboardPadding = MediaQuery.of(context).viewInsets.bottom;
    final systemBottomPadding = MediaQuery.of(context).padding.bottom;

    final voiceText = widget.payload.voiceScript.isNotEmpty
        ? widget.payload.voiceScript
        : widget.payload.notifBody;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        24 + systemBottomPadding + keyboardPadding,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFFFFF0ED),
                  backgroundImage: imageProvider,
                  child: imageProvider == null
                      ? Text(
                          widget.payload.occasionType.icon,
                          style: const TextStyle(fontSize: 20),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.payload.notifTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E2238),
                        ),
                      ),
                      if (widget.payload.relation.isNotEmpty)
                        Text(
                          '${widget.payload.memberName} • ${widget.payload.relation}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Color(0xFF6B7280)),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Voice Assistant Speech Bubble + Replay Button
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7F6),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.record_voice_over_rounded,
                    color: Color(0xFFFF6B6B),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '"$voiceText"',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF1E2238),
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _speakScript,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6B6B),
                      foregroundColor: Colors.white,
                    ),
                    icon: Icon(
                      _isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
                      size: 18,
                    ),
                    tooltip: _isSpeaking ? 'Stop Speaking' : 'Play Announcement',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (!_showWishComposer) ...[
              // Action 1: Personalized Wish Generator
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => setState(() => _showWishComposer = true),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B6B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(
                    _primaryWishButtonLabel(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Action 2: Remind Me Later (Snooze)
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _showSnoozeOptions = !_showSnoozeOptions),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  foregroundColor: const Color(0xFF1E2238),
                  side: BorderSide(
                    color: const Color(0xFFFF6B6B).withValues(alpha: 0.35),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(
                  Icons.snooze_rounded,
                  size: 18,
                  color: Color(0xFFFF6B6B),
                ),
                label: const Text(
                  'Remind Me Later',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),

              if (_showSnoozeOptions) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('10 mins'),
                      onPressed: () =>
                          _snoozeFor(const Duration(minutes: 10), '10 minutes'),
                    ),
                    ActionChip(
                      label: const Text('30 mins'),
                      onPressed: () =>
                          _snoozeFor(const Duration(minutes: 30), '30 minutes'),
                    ),
                    ActionChip(
                      label: const Text('1 hour'),
                      onPressed: () =>
                          _snoozeFor(const Duration(hours: 1), '1 hour'),
                    ),
                    ActionChip(
                      label: const Text('Tomorrow 9 AM'),
                      onPressed: () {
                        final now = DateTime.now();
                        final tomorrow9 = DateTime(
                          now.year,
                          now.month,
                          now.day + 1,
                          9,
                          0,
                        );
                        _snoozeFor(
                          tomorrow9.difference(now),
                          'Tomorrow at 9:00 AM',
                        );
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),

              // Row for View Details + Dismiss
              Row(
                children: [
                  if (member != null) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final nav = Navigator.of(context);
                          nav.pop();
                          nav.push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  MemberDetailsScreen(memberId: member.id),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          foregroundColor: const Color(0xFF1E2238),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.person_outline_rounded, size: 18),
                        label: const Text('View Details'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        foregroundColor: const Color(0xFF6B7280),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Dismiss',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Personalized Message Composer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Personalized Wish Draft',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E2238),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _showWishComposer = false),
                    child: const Text(
                      'Back',
                      style: TextStyle(color: Color(0xFFFF6B6B)),
                    ),
                  ),
                ],
              ),
              if (_templates.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _templates.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final tpl = entry.value;
                    final selected = idx == _selectedWishIndex;
                    return ChoiceChip(
                      label: Text(
                        '${tpl.emoji} ${tpl.label}',
                        style: TextStyle(
                          fontSize: 12,
                          color: selected ? Colors.white : const Color(0xFF1E2238),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      selected: selected,
                      selectedColor: const Color(0xFFFF6B6B),
                      backgroundColor: const Color(0xFFF3F4F6),
                      side: BorderSide(
                        color: selected
                            ? const Color(0xFFFF6B6B)
                            : const Color(0xFFE5E7EB),
                      ),
                      onSelected: (sel) {
                        if (sel) {
                          setState(() {
                            _selectedWishIndex = idx;
                            _wishController.text = tpl.message;
                          });
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _wishController,
                maxLines: 4,
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E2238)),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFF8F9FD),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: const Color(0xFFFF6B6B).withValues(alpha: 0.25),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: Color(0xFFFF6B6B),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: _wishController.text.trim()),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Message copied to clipboard! 📋'),
                            backgroundColor: Color(0xFF10B981),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        foregroundColor: const Color(0xFF1E2238),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final encoded = Uri.encodeComponent(
                          _wishController.text.trim(),
                        );
                        _confirmAndLaunchExternal(
                          appLabel: 'Messages (SMS)',
                          uri: Uri.parse('sms:?body=$encoded'),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        foregroundColor: const Color(0xFFFF6B6B),
                        side: BorderSide(
                          color: const Color(0xFFFF6B6B).withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.sms_outlined, size: 16),
                      label: const Text('SMS'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        final encoded = Uri.encodeComponent(
                          _wishController.text.trim(),
                        );
                        _confirmAndLaunchExternal(
                          appLabel: 'WhatsApp',
                          uri: Uri.parse('https://wa.me/?text=$encoded'),
                        );
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.chat_rounded, size: 16),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
