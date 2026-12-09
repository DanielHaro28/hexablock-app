import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart' show Coord, Shape;

import '../../theme/app_motion.dart';
import 'fit_keys.dart';

/// Shows a piece of the tray turning when its orientation changes (HF-03,
/// "Movimiento" of the design system).
///
/// The new orientation is already in [child]: it spins in from one step
/// back, 200 ms ease-out. If the device asks to reduce motion, it does not
/// spin: it only fades in, 180 ms. The first time it is built it shows the
/// piece still.
final class FitTurn<C extends Coord> extends StatefulWidget {
  /// Animates [child] each time [orientation] changes. [index] is the place
  /// of the piece in the level, for the keys.
  const FitTurn({
    required this.index,
    required this.orientation,
    required this.child,
    super.key,
  });

  /// The place of the piece in the level.
  final int index;

  /// The orientation of the piece: it spins when it changes.
  final Shape<C> orientation;

  /// The piece, drawn in its current orientation.
  final Widget child;

  /// One step of the hexagonal board: 60°. The only layout the app draws
  /// for now (HL-01); the square and cube layouts will bring theirs.
  static const _step = math.pi / 3;

  @override
  State<FitTurn<C>> createState() => _FitTurnState<C>();
}

final class _FitTurnState<C extends Coord> extends State<FitTurn<C>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.rotate,
    value: 1,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

  @override
  void didUpdateWidget(FitTurn<C> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orientation == widget.orientation) return;
    _controller.duration = MediaQuery.disableAnimationsOf(context)
        ? AppMotion.reducedFade
        : AppMotion.rotate;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(
        key: FitKeys.turnFade(widget.index),
        opacity: _progress,
        child: widget.child,
      );
    }
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) => Transform.rotate(
        key: FitKeys.turnSpin(widget.index),
        angle: -FitTurn._step * (1 - _progress.value),
        child: child,
      ),
    );
  }
}
