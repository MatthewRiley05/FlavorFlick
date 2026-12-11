import 'package:flutter/material.dart';

/// Mihon-inspired navigation icon that animates (rotates and/or pops) and
/// transitions from an outlined icon to a filled icon when selected.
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
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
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
        final t = _controller.value;
        // Subtle pop peaking mid-animation when transitioning to selected.
        final pop = 1.0 + 0.16 * Curves.easeOut.transform((1.0 - (2 * t - 1).abs()).clamp(0.0, 1.0));
        final turns = widget.turnsOnSelect * Curves.easeOutBack.transform(t);

        return Transform.rotate(
          angle: turns * 2 * 3.141592653589793,
          child: Transform.scale(
            scale: pop,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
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
