import 'dart:async';
import 'package:flutter/material.dart';
import '../models/note_item.dart';
import '../services/news_service.dart';
import '../services/notification_service.dart';
import '../services/rimmi_voice_assistant.dart';
import '../services/weather_service.dart';
import '../widgets/app_background.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/family_scope.dart';
import '../widgets/rimmi_assistant_sheet.dart';
import '../widgets/smart_reminder_assistant_sheet.dart';
import 'add_member_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'note_editor_screen.dart';
import 'notes_screen.dart';
import 'voice_settings_screen.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  StreamSubscription<SmartReminderActionEvent>? _actionSub;
  final RimmiVoiceAssistant _rimmi = RimmiVoiceAssistant();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _actionSub = NotificationService().actionStream.listen(_handleSmartAction);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService().requestPermissions();
      WeatherService().initialize();
      NewsService().initialize();
      final pending = NotificationService().consumePendingLaunchAction();
      if (pending != null) {
        _handleSmartAction(pending);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rimmi.attachController(FamilyScope.of(context));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _rimmi.handleAppLifecycleChanged(state == AppLifecycleState.resumed);
  }

  void _handleSmartAction(SmartReminderActionEvent event) {
    if (!mounted) return;
    SmartReminderAssistantSheet.show(
      context,
      payload: event.payload,
      openWishComposerInitially: event.actionId == 'action_wish',
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _actionSub?.cancel();
    super.dispose();
  }

  void _navigateToAddMember() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddMemberScreen(),
      ),
    );
  }

  void _handleAddPressed() {
    if (_currentIndex == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const NoteEditorScreen(
            initialKind: NoteKind.checklist,
          ),
        ),
      );
    } else {
      _navigateToAddMember();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  HomeScreen(onOpenAddMember: _navigateToAddMember),
                  const NotesScreen(),
                  const VoiceReminderSettingsScreen(showBackButton: false),
                  const MoreScreen(),
                ],
              ),
            ),
            ListenableBuilder(
              listenable: _rimmi,
              builder: (context, _) {
                final showStrip = _rimmi.handsFreeMode ||
                    _rimmi.isListening ||
                    _rimmi.isSpeakingReply;
                if (!showStrip) return const SizedBox.shrink();
                return _buildGlobalRimmiStrip(context);
              },
            ),
          ],
        ),
        bottomNavigationBar: AppBottomNavBar(
          currentIndex: _currentIndex,
          onTabSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          onAddPressed: _handleAddPressed,
        ),
      ),
    );
  }

  Widget _buildGlobalRimmiStrip(BuildContext context) {
    final statusText = _rimmi.isSpeakingReply
        ? 'Rimmi is speaking...'
        : _rimmi.liveTranscript.isNotEmpty
            ? '"${_rimmi.liveTranscript}"'
            : _rimmi.awaitingFollowUp
                ? 'Listening for your command...'
                : 'Say "Hey Rimmi" anytime';

    return Material(
      color: const Color(0xFFFFF0ED),
      child: InkWell(
        onTap: () => showRimmiAssistantSheet(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.28),
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                _rimmi.isSpeakingReply
                    ? Icons.volume_up_rounded
                    : Icons.graphic_eq_rounded,
                size: 18,
                color: const Color(0xFFFF6B6B),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E2238),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _rimmi.stopAllListening,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFFF6B6B),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Stop',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
