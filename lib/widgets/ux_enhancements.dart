import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:shimmer/shimmer.dart';

/// Custom loading animations and states for improved UX
class UXEnhancements {
  // Staggered animation for list items
  static Widget staggeredListAnimation({
    required int index,
    required Widget child,
    Duration delay = const Duration(milliseconds: 100),
  }) {
    return AnimationConfiguration.staggeredList(
      position: index,
      delay: delay,
      child: SlideAnimation(
        verticalOffset: 50.0,
        child: FadeInAnimation(child: child),
      ),
    );
  }

  // Staggered animation for grid items
  static Widget staggeredGridAnimation({
    required int index,
    required Widget child,
    int columnCount = 2,
    Duration delay = const Duration(milliseconds: 100),
  }) {
    return AnimationConfiguration.staggeredGrid(
      position: index,
      columnCount: columnCount,
      delay: delay,
      child: ScaleAnimation(child: FadeInAnimation(child: child)),
    );
  }

  // Shimmer loading effect
  static Widget shimmerLoading({
    required Widget child,
    Color? baseColor,
    Color? highlightColor,
  }) {
    return Shimmer.fromColors(
      baseColor: baseColor ?? Colors.grey[300]!,
      highlightColor: highlightColor ?? Colors.grey[100]!,
      child: child,
    );
  }

  // Card shimmer placeholder
  static Widget cardShimmerPlaceholder({
    double height = 120,
    EdgeInsets margin = const EdgeInsets.all(8),
  }) {
    return shimmerLoading(
      child: Container(
        height: height,
        margin: margin,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // List item shimmer placeholder
  static Widget listItemShimmerPlaceholder() {
    return shimmerLoading(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 200,
                    height: 12,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Page transition animation
  static Route<T> pageTransition<T>({
    required Widget page,
    PageTransitionType type = PageTransitionType.slideRight,
  }) {
    switch (type) {
      case PageTransitionType.slideRight:
        return PageRouteBuilder<T>(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0);
            const end = Offset.zero;
            const curve = Curves.ease;

            var tween = Tween(begin: begin, end: end).chain(
              CurveTween(curve: curve),
            );

            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          },
        );
      case PageTransitionType.slideUp:
        return PageRouteBuilder<T>(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(0.0, 1.0);
            const end = Offset.zero;
            const curve = Curves.ease;

            var tween = Tween(begin: begin, end: end).chain(
              CurveTween(curve: curve),
            );

            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          },
        );
      case PageTransitionType.fade:
        return PageRouteBuilder<T>(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        );
      case PageTransitionType.scale:
        return PageRouteBuilder<T>(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return ScaleTransition(scale: animation, child: child);
          },
        );
    }
  }

  // Smooth scroll behavior
  static Widget smoothScrollView({
    required List<Widget> children,
    ScrollPhysics? physics,
    EdgeInsetsGeometry? padding,
  }) {
    return SingleChildScrollView(
      physics: physics ?? const BouncingScrollPhysics(),
      padding: padding,
      child: AnimationLimiter(
        child: Column(
          children: AnimationConfiguration.toStaggeredList(
            duration: const Duration(milliseconds: 375),
            childAnimationBuilder: (widget) => SlideAnimation(
              horizontalOffset: 50.0,
              child: FadeInAnimation(child: widget),
            ),
            children: children,
          ),
        ),
      ),
    );
  }

  // Floating action button with animation
  static Widget animatedFAB({
    required VoidCallback onPressed,
    required Widget icon,
    String? tooltip,
    Color? backgroundColor,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      child: FloatingActionButton(
        onPressed: onPressed,
        tooltip: tooltip,
        backgroundColor: backgroundColor,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: icon,
        ),
      ),
    );
  }

  // Animated counter widget
  static Widget animatedCounter({
    required int count,
    Duration duration = const Duration(milliseconds: 500),
    TextStyle? style,
  }) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: count),
      duration: duration,
      builder: (context, value, child) {
        return Text(
          value.toString(),
          style: style,
        );
      },
    );
  }

  // Bouncing widget animation
  static Widget bouncingAnimation({
    required Widget child,
    Duration duration = const Duration(milliseconds: 1500),
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: duration,
      builder: (context, value, child) {
        return Transform.scale(
          scale: 1.0 + (0.1 * (1.0 - value)),
          child: child,
        );
      },
      child: child,
    );
  }

  // Loading overlay
  static Widget loadingOverlay({
    required bool isLoading,
    required Widget child,
    String? message,
  }) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: Colors.black54,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  // Expandable card animation
  static Widget expandableCard({
    required Widget header,
    required Widget content,
    bool initiallyExpanded = false,
    Duration duration = const Duration(milliseconds: 300),
  }) {
    return AnimatedContainer(
      duration: duration,
      child: ExpansionTile(
        title: header,
        initiallyExpanded: initiallyExpanded,
        children: [
          AnimatedContainer(
            duration: duration,
            child: content,
          ),
        ],
      ),
    );
  }
}

enum PageTransitionType {
  slideRight,
  slideUp,
  fade,
  scale,
}

/// Enhanced loading states for better user experience
class LoadingStates {
  static Widget circularProgress(BuildContext context, {Color? color}) {
    return Center(
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(
          color ?? Theme.of(context).primaryColor,
        ),
      ),
    );
  }

  static Widget linearProgress(BuildContext context, {Color? color}) {
    return LinearProgressIndicator(
      valueColor: AlwaysStoppedAnimation<Color>(
        color ?? Theme.of(context).primaryColor,
      ),
    );
  }

  static Widget customSpinner() {
    return const Center(
      child: SizedBox(
        width: 50,
        height: 50,
        child: CircularProgressIndicator(
          strokeWidth: 3,
        ),
      ),
    );
  }

  static Widget skeletonLoader() {
    return UXEnhancements.shimmerLoading(
      child: Column(
        children: List.generate(
          5,
          (index) => UXEnhancements.listItemShimmerPlaceholder(),
        ),
      ),
    );
  }
}
