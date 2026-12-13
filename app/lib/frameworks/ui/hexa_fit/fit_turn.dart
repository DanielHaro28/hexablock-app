import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../theme/app_motion.dart';
import 'fit_keys.dart';

/// Shows a piece of the tray turning when its orientation changes (HF-03, T-35).
final class FitTurn extends StatefulWidget {
  /// Animates [child] each time [cells] changes. [index] is the place
  /// of the piece in the level, for the keys.
  const FitTurn({
    required this.index,
    required this.cells,
    required this.child,
    super.key,
  });

  /// The place of the piece in the level.
  final int index;

  /// The orientation cells of the piece: it spins when they change.
  final List<String> cells;

  /// The piece, drawn in its current orientation.
  final Widget child;

  /// One step of the hexagonal board: 60°.
  static const _step = math.pi / 3;

  @override
  State<FitTurn> createState() => _FitTurnState();
}

final class _FitTurnState extends State<FitTurn>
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
  void didUpdateWidget(FitTurn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_sameCells(oldWidget.cells, widget.cells)) return;
    _controller.duration = MediaQuery.disableAnimationsOf(context)
        ? AppMotion.reducedFade
        : AppMotion.rotate;
    _controller.forward(from: 0);
  }

  static bool _sameCells(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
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
