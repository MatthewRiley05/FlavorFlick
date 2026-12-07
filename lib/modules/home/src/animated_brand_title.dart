import 'package:flutter/material.dart';

/// Stylized Material 3 wordmark that reveals itself smoothly from left to right
/// on launch and pull-to-refresh.
class AnimatedBrandTitle extends StatefulWidget {
  const AnimatedBrandTitle({super.key, this.pulseTrigger = 0});

  final int pulseTrigger;

  @override
  State<AnimatedBrandTitle> createState() => _AnimatedBrandTitleState();
}

class _AnimatedBrandTitleState extends State<AnimatedBrandTitle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _reveal;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _reveal = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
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

    final wordmark = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Flavor',
          style: baseStyle?.copyWith(color: theme.colorScheme.onSurface),
        ),
        Text(
          'Flick',
          style: baseStyle?.copyWith(color: const Color(0xFFFF5E4D)),
        ),
      ],
    );

    return AnimatedBuilder(
      animation: _reveal,
      builder: (_, child) {
        final t = _reveal.value;
        // Soft-edged left-to-right mask so the wordmark writes itself smoothly.
        final lead = (t * 1.25).clamp(0.0, 1.25);
        final feather = (lead - 0.22).clamp(0.0, 1.0);

        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: [feather, lead.clamp(0.0, 1.0)],
            colors: const [Colors.white, Colors.transparent],
          ).createShader(bounds),
          child: child,
        );
      },
      child: wordmark,
    );
  }
}
