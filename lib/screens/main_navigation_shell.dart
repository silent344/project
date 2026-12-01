import 'dart:async';
import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import '../widgets/app_background.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/smart_reminder_assistant_sheet.dart';
import 'add_member_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;
  StreamSubscription<SmartReminderActionEvent>? _actionSub;

  @override
  void initState() {
    super.initState();
    _actionSub = NotificationService().actionStream.listen(_handleSmartAction);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService().requestPermissions();
      final pending = NotificationService().consumePendingLaunchAction();
      if (pending != null) {
        _handleSmartAction(pending);
      }
    });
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

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IndexedStack(
          index: _currentIndex,
          children: [
            HomeScreen(onOpenAddMember: _navigateToAddMember),
            const MoreScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNavBar(
          currentIndex: _currentIndex,
          onTabSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          onAddPressed: _navigateToAddMember,
        ),
      ),
    );
  }
}
