import 'package:flutter/material.dart';
import 'animations/animated_scale_button.dart';

class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onAddPressed;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF00D4FF);
    const unselectedColor = Colors.white54;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF131B3A),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Home Tab
              AnimatedScaleButton(
                onPressed: () => onTabSelected(0),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.home_rounded,
                        color: currentIndex == 0 ? primaryColor : unselectedColor,
                        size: 24,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Home',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: currentIndex == 0 ? FontWeight.bold : FontWeight.w500,
                          color: currentIndex == 0 ? primaryColor : unselectedColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Center Floating Add Button
              AnimatedScaleButton(
                onPressed: onAddPressed,
                scaleDown: 0.9,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),

              // More Tab
              AnimatedScaleButton(
                onPressed: () => onTabSelected(1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.grid_view_rounded,
                        color: currentIndex == 1 ? primaryColor : unselectedColor,
                        size: 22,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'More',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: currentIndex == 1 ? FontWeight.bold : FontWeight.w500,
                          color: currentIndex == 1 ? primaryColor : unselectedColor,
                        ),
                      ),
                    ],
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
