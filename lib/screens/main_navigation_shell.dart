import 'package:flutter/material.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../services/notification_service.dart';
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
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFC),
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
    );
  }
}
