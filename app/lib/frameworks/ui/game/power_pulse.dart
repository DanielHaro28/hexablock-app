import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';

/// The common animation of using a power (RN-POD-42): [child] swells and
/// settles each time [uses] grows. Without animations it stays still.
final class PowerPulse extends StatefulWidget {
  /// A [child] that pulses when [uses] grows.
  const PowerPulse({required this.uses, required this.child, super.key});

  /// The powers used in the game.
  final int uses;

  /// What pulses.
  final Widget child;

  @override
  State<PowerPulse> createState() => _PowerPulseState();
}

final class _PowerPulseState extends State<PowerPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.nudge,
  );

  @override
  void didUpdateWidget(PowerPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.uses > oldWidget.uses && !reduced) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => Transform.scale(
      scale:
          1 + AppSizes.powerPulseSwell * math.sin(math.pi * _controller.value),
      child: child,
    ),
    child: widget.child,
  );
}
