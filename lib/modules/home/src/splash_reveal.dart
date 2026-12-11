import 'package:flutter/material.dart';

/// Reveals [child] with a center-out circular expansion and subtle zoom-in
/// when the app first launches, creating a smooth handoff from the system
/// splash screen.
class SplashReveal extends StatefulWidget {
  const SplashReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 460),
  });

  final Widget child;
  final Duration duration;

  @override
  State<SplashReveal> createState() => _SplashRevealState();
}

class _SplashRevealState extends State<SplashReveal>
    with SingleTickerProviderStateMixin {
  static const Curve _emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);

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

    return ColoredBox(
      color: backdropColor,
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final t = _emphasizedDecelerate.transform(_controller.value);
          final opacity = const Interval(
            0.0,
            0.4,
            curve: Curves.easeOut,
          ).transform(t);
          final scale = 0.90 + 0.10 * t;

          return ClipPath(
            clipper: _CircleRevealClipper(progress: t),
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: scale,
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CircleRevealClipper extends CustomClipper<Path> {
  const _CircleRevealClipper({required this.progress});

  final double progress;

  @override
  Path getClip(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = center.distance * progress;
    return Path()..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(covariant _CircleRevealClipper oldClipper) {
    return oldClipper.progress != progress;
  }
}
