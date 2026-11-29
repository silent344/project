import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

class CategoryCarousel3D extends StatefulWidget {
  final List<Widget> items;
  final double viewportFraction;
  final Duration autoScrollInterval;

  const CategoryCarousel3D({
    super.key,
    required this.items,
    this.viewportFraction = 0.55,
    this.autoScrollInterval = const Duration(seconds: 3),
  });

  @override
  State<CategoryCarousel3D> createState() => _CategoryCarousel3DState();
}

class _CategoryCarousel3DState extends State<CategoryCarousel3D> {
  late PageController _pageController;
  Timer? _autoScrollTimer;
  double _currentPage = 10000.0; // Start at a large number for infinite scroll

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: _currentPage.toInt(),
      viewportFraction: widget.viewportFraction,
    );

    _pageController.addListener(() {
      if (_pageController.page != null) {
        setState(() {
          _currentPage = _pageController.page!;
        });
      }
    });

    _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(widget.autoScrollInterval, (timer) {
      if (_pageController.hasClients) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 800),
          curve: Curves.fastOutSlowIn,
        );
      }
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox();

    return SizedBox(
      height: 240, // Height for the 3D cards
      child: GestureDetector(
        onPanDown: (_) => _stopAutoScroll(),
        onPanCancel: () => _startAutoScroll(),
        onPanEnd: (_) => _startAutoScroll(),
        child: PageView.builder(
          controller: _pageController,
          itemBuilder: (context, index) {
            final int itemIndex = index % widget.items.length;
            final double pageOffset = _currentPage - index;

            // Math for 3D Carousel
            double scale = max(0.75, 1 - (pageOffset.abs() * 0.25));
            double opacity = max(0.4, 1 - (pageOffset.abs() * 0.5));
            
            // Rotation
            double rotationY = pageOffset * 0.6; // Control the steepness of the angle

            final Matrix4 matrix = Matrix4.identity()
              ..setEntry(3, 2, 0.0015) // Perspective
              ..rotateY(rotationY)
              ..scaleByDouble(scale, scale, 1.0, 1.0);

            return Opacity(
              opacity: opacity,
              child: Transform(
                transform: matrix,
                alignment: Alignment.center,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: widget.items[itemIndex],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
