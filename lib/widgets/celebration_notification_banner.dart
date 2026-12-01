import 'dart:async';
import 'package:flutter/material.dart';

class CelebrationBanner {
  static final GlobalKey<NavigatorState> globalNavigatorKey =
      GlobalKey<NavigatorState>();

  static String? _lastBannerTitle;
  static DateTime? _lastBannerTime;

  static void showGlobal({
    required String title,
    required String body,
    Duration duration = const Duration(seconds: 7),
    VoidCallback? onTap,
    String? actionLabel,
  }) {
    final now = DateTime.now();
    if (_lastBannerTitle == title &&
        _lastBannerTime != null &&
        now.difference(_lastBannerTime!).inSeconds < 15) {
      return;
    }
    _lastBannerTitle = title;
    _lastBannerTime = now;

    final overlay = globalNavigatorKey.currentState?.overlay ??
        (globalNavigatorKey.currentContext != null
            ? Overlay.maybeOf(globalNavigatorKey.currentContext!)
            : null);

    if (overlay != null) {
      _insertBanner(
        overlay,
        title: title,
        body: body,
        duration: duration,
        onTap: onTap,
        actionLabel: actionLabel,
      );
    }
  }

  static void startCountdownAlarm({
    required int seconds,
    required String title,
    required String body,
    VoidCallback? onTap,
  }) {
    final overlay = globalNavigatorKey.currentState?.overlay;
    if (overlay == null) return;

    if (_currentEntry != null && _currentEntry!.mounted) {
      _currentEntry!.remove();
      _currentEntry = null;
    }

    late OverlayEntry entry;

    void remove() {
      if (entry.mounted) {
        entry.remove();
        if (_currentEntry == entry) {
          _currentEntry = null;
        }
      }
    }

    entry = OverlayEntry(
      builder: (ctx) => _CountdownAlarmBannerWidget(
        totalSeconds: seconds,
        title: title,
        body: body,
        onDismiss: remove,
        onComplete: () {
          remove();
          showGlobal(
            title: title,
            body: body,
            onTap: onTap,
            actionLabel: onTap != null ? 'Open Voice Assistant' : null,
          );
        },
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);
  }

  static void show(
    BuildContext context, {
    required String title,
    required String body,
    Duration duration = const Duration(seconds: 6),
    VoidCallback? onTap,
    String? actionLabel,
  }) {
    final overlay = globalNavigatorKey.currentState?.overlay ??
        Overlay.maybeOf(context);
    if (overlay == null) return;

    _insertBanner(
      overlay,
      title: title,
      body: body,
      duration: duration,
      onTap: onTap,
      actionLabel: actionLabel,
    );
  }

  static OverlayEntry? _currentEntry;

  static void _insertBanner(
    OverlayState overlay, {
    required String title,
    required String body,
    required Duration duration,
    VoidCallback? onTap,
    String? actionLabel,
  }) {
    // Clean up previous banner if active
    if (_currentEntry != null && _currentEntry!.mounted) {
      _currentEntry!.remove();
      _currentEntry = null;
    }

    late OverlayEntry entry;
    Timer? dismissTimer;

    void remove() {
      dismissTimer?.cancel();
      if (entry.mounted) {
        entry.remove();
        if (_currentEntry == entry) {
          _currentEntry = null;
        }
      }
    }

    entry = OverlayEntry(
      builder: (ctx) => _CelebrationBannerWidget(
        title: title,
        body: body,
        onDismiss: remove,
        onTap: onTap != null
            ? () {
                remove();
                onTap();
              }
            : null,
        actionLabel: actionLabel,
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);
    dismissTimer = Timer(duration, remove);
  }
}

class _CelebrationBannerWidget extends StatefulWidget {
  final String title;
  final String body;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;
  final String? actionLabel;

  const _CelebrationBannerWidget({
    required this.title,
    required this.body,
    required this.onDismiss,
    this.onTap,
    this.actionLabel,
  });

  @override
  State<_CelebrationBannerWidget> createState() => _CelebrationBannerWidgetState();
}

class _CelebrationBannerWidgetState extends State<_CelebrationBannerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
  }

  void _dismiss() async {
    await _controller.reverse();
    widget.onDismiss();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Positioned(
      top: media.padding.top + 10,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _offsetAnimation,
            child: Align(
              alignment: Alignment.topCenter,
              child: Dismissible(
                key: const Key('celebration_banner'),
                direction: DismissDirection.up,
                onDismissed: (_) => widget.onDismiss(),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 480),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E2430) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF6B6B).withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                    spreadRadius: 2,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(
                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.card_giftcard_rounded,
                          size: 16,
                          color: Color(0xFFFF6B6B),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Special Date Reminder • just now',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: _dismiss,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Content Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : const Color(0xFF1E293B),
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.body,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.grey[300] : const Color(0xFF475569),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // 3D Cake / Celebratory Illustration
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFECEB), Color(0xFFFFE0DC)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFFF6B6B).withValues(alpha: 0.25),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          '🎂',
                          style: TextStyle(fontSize: 32),
                        ),
                      ),
                    ],
                  ),
                  if (widget.onTap != null) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: widget.onTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B6B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: Text(
                          widget.actionLabel ?? 'Smart Assistant & Wishes',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          ),
        ),
        ),
      ),
    );
  }
}

class _CountdownAlarmBannerWidget extends StatefulWidget {
  final int totalSeconds;
  final String title;
  final String body;
  final VoidCallback onDismiss;
  final VoidCallback onComplete;

  const _CountdownAlarmBannerWidget({
    required this.totalSeconds,
    required this.title,
    required this.body,
    required this.onDismiss,
    required this.onComplete,
  });

  @override
  State<_CountdownAlarmBannerWidget> createState() => _CountdownAlarmBannerWidgetState();
}

class _CountdownAlarmBannerWidgetState extends State<_CountdownAlarmBannerWidget>
    with SingleTickerProviderStateMixin {
  late int _remaining;
  Timer? _timer;
  late AnimationController _animController;
  late Animation<Offset> _offsetAnimation;

  @override
  void initState() {
    super.initState();
    _remaining = widget.totalSeconds;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic));
    _animController.forward();

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remaining <= 1) {
        t.cancel();
        widget.onComplete();
      } else {
        setState(() {
          _remaining--;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = _remaining / widget.totalSeconds;

    return Positioned(
      top: media.padding.top + 10,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: SlideTransition(
          position: _offsetAnimation,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2430) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF6B6B).withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
              border: Border.all(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.alarm_on_rounded,
                        size: 16,
                        color: Color(0xFFFF6B6B),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Alarm Scheduled • $_remaining seconds remaining',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFF6B6B),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: widget.onDismiss,
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFF6B6B)),
                    minHeight: 5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Alert will ring and display: ${widget.title}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
