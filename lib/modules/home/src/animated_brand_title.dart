import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Stylized Material 3 wordmark that animates on launch and on pull-to-refresh.
class AnimatedBrandTitle extends StatefulWidget {
  const AnimatedBrandTitle({super.key, this.pulseTrigger = 0});

  final int pulseTrigger;

  @override
  State<AnimatedBrandTitle> createState() => _AnimatedBrandTitleState();
}

class _AnimatedBrandTitleState extends State<AnimatedBrandTitle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _flavorSlide;
  late final Animation<double> _flickAngle;
  late final Animation<double> _flickScale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _flavorSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _flickAngle = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: -0.14, end: 0.08), weight: 55),
      TweenSequenceItem(tween: Tween(begin: 0.08, end: 0.0), weight: 45),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _flickScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.85, end: 1.08), weight: 55),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 45),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant AnimatedBrandTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pulseTrigger != widget.pulseTrigger) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseStyle = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
    );

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _flavorSlide,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Flavor',
              style: baseStyle?.copyWith(color: theme.colorScheme.onSurface),
            ),
            AnimatedBuilder(
              animation: _controller,
              builder: (_, child) => Transform.rotate(
                angle: _flickAngle.value * math.pi,
                child: Transform.scale(scale: _flickScale.value, child: child),
              ),
              child: Text(
                'Flick',
                style: baseStyle?.copyWith(color: const Color(0xFFFF5E4D)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
