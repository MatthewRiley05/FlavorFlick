import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Navigation icon that animates smoothly (gentle pop and/or rotation) and
/// crossfades from outlined to filled when selected.
class AnimatedNavIcon extends StatefulWidget {
  const AnimatedNavIcon({
    super.key,
    required this.selected,
    required this.outlinedIcon,
    required this.filledIcon,
    this.turnsOnSelect = 0.0,
  });

  final bool selected;
  final IconData outlinedIcon;
  final IconData filledIcon;
  final double turnsOnSelect;

  @override
  State<AnimatedNavIcon> createState() => _AnimatedNavIconState();
}

class _AnimatedNavIconState extends State<AnimatedNavIcon>
    with SingleTickerProviderStateMixin {
  static const Curve _smoothEase = Cubic(0.22, 1.0, 0.36, 1.0);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 320),
      value: widget.selected ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedNavIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected) {
      if (widget.selected) {
        _controller.forward(from: 0.0);
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _smoothEase.transform(_controller.value);
        final pop =
            1.0 + 0.12 * math.sin(math.pi * Curves.easeInOut.transform(_controller.value));
        final turns = widget.turnsOnSelect * t;

        return Transform.rotate(
          angle: turns * 2 * math.pi,
          child: Transform.scale(
            scale: pop,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: Icon(
                widget.selected ? widget.filledIcon : widget.outlinedIcon,
                key: ValueKey(widget.selected),
              ),
            ),
          ),
        );
      },
    );
  }
}
