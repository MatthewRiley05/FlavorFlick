import 'package:flutter/material.dart';

/// Reveals [child] on app launch with a byair-style icon zoom-through:
/// the centered FlavorFlick logo expands outward while fading away, revealing
/// the home screen emerging from the center.
class SplashReveal extends StatefulWidget {
  const SplashReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 620),
  });

  final Widget child;
  final Duration duration;

  @override
  State<SplashReveal> createState() => _SplashRevealState();
}

class _SplashRevealState extends State<SplashReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _done = true);
        }
      });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;

    final backdropColor = Theme.of(context).scaffoldBackgroundColor;

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final raw = _controller.value;

        // Hold briefly (0..0.14) so the centered icon registers, then expand.
        final expandT = const Interval(
          0.14,
          1.0,
          curve: Cubic(0.32, 0.0, 0.15, 1.0),
        ).transform(raw);

        // Logo zooms out toward the viewer (1x -> 8x) and fades out.
        final logoScale = 1.0 + 7.0 * Curves.easeInCubic.transform(expandT);
        final logoOpacity =
            1.0 - const Interval(0.30, 0.90, curve: Curves.easeOut).transform(expandT);

        // Backdrop clears slightly ahead of the logo finishing.
        final backdropOpacity =
            1.0 - const Interval(0.20, 0.85, curve: Curves.easeOut).transform(expandT);

        // Home screen scales up gently from center as it is revealed.
        final contentScale = 0.92 + 0.08 * Curves.easeOutCubic.transform(expandT);
        final contentOpacity =
            const Interval(0.10, 0.75, curve: Curves.easeOut).transform(expandT);

        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: backdropColor),
            Opacity(
              opacity: contentOpacity.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: contentScale,
                child: child,
              ),
            ),
            IgnorePointer(
              child: Opacity(
                opacity: backdropOpacity.clamp(0.0, 1.0),
                child: ColoredBox(color: backdropColor),
              ),
            ),
            IgnorePointer(
              child: Center(
                child: Opacity(
                  opacity: logoOpacity.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: logoScale,
                    child: Image.asset(
                      'assets/icon/FlavorFlick_Foreground.png',
                      width: 128,
                      height: 128,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
