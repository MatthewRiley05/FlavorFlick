import 'package:flutter/material.dart';

/// An indexed stack that animates between children using a Material 3
/// directional shared-axis (horizontal slide + subtle scale + fade) transition
/// while keeping every child's state mounted.
class SharedAxisIndexedStack extends StatefulWidget {
  const SharedAxisIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 360),
  });

  final int index;
  final List<Widget> children;
  final Duration duration;

  @override
  State<SharedAxisIndexedStack> createState() => _SharedAxisIndexedStackState();
}

class _SharedAxisIndexedStackState extends State<SharedAxisIndexedStack>
    with SingleTickerProviderStateMixin {
  static const Curve _emphasizedDecelerate = Cubic(0.22, 1.0, 0.36, 1.0);

  late final AnimationController _controller;
  late int _currentIndex;
  int? _previousIndex;
  bool _isForward = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.index;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _previousIndex = null);
        }
      });
  }

  @override
  void didUpdateWidget(covariant SharedAxisIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.index != _currentIndex) {
      _previousIndex = _currentIndex;
      _isForward = widget.index > _currentIndex;
      _currentIndex = widget.index;
      _controller.forward(from: 0.0);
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
        final t = _emphasizedDecelerate.transform(_controller.value);
        final isAnimating =
            _previousIndex != null && _controller.status != AnimationStatus.completed;
        final direction = _isForward ? 1.0 : -1.0;

        return Stack(
          fit: StackFit.expand,
          children: List.generate(widget.children.length, (i) {
            final isCurrent = i == _currentIndex;
            final isPrevious = isAnimating && i == _previousIndex;
            final isVisible = isCurrent || isPrevious;

            double opacity = isCurrent ? 1.0 : 0.0;
            double slideX = 0.0;
            double scale = 1.0;

            if (isAnimating) {
              if (isCurrent) {
                // Fade in smoothly after the outgoing view starts clearing.
                opacity = Interval(0.15, 1.0, curve: Curves.easeOut).transform(t);
                slideX = direction * 0.06 * (1.0 - t);
                scale = 0.97 + 0.03 * t;
              } else if (isPrevious) {
                opacity =
                    1.0 - const Interval(0.0, 0.55, curve: Curves.easeIn).transform(t);
                slideX = -direction * 0.06 * t;
                scale = 1.0 - 0.03 * t;
              }
            }

            return Visibility(
              visible: isVisible,
              maintainState: true,
              child: IgnorePointer(
                ignoring: !isCurrent,
                child: TickerMode(
                  enabled: isVisible,
                  child: Opacity(
                    opacity: opacity.clamp(0.0, 1.0),
                    child: FractionalTranslation(
                      translation: Offset(slideX, 0.0),
                      child: Transform.scale(
                        scale: scale,
                        child: widget.children[i],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
