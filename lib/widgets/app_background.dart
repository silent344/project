import 'package:flutter/material.dart';

class AppBackground extends StatelessWidget {
  final Widget child;
  final String assetPath;
  final Color fallbackColor;

  const AppBackground({
    super.key,
    required this.child,
    this.assetPath = 'assets/images/app_bg.jpg',
    this.fallbackColor = const Color(0xFFFFF0EE),
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            assetPath,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stackTrace) => ColoredBox(
              color: fallbackColor,
            ),
          ),
        ),
        child,
      ],
    );
  }
}
