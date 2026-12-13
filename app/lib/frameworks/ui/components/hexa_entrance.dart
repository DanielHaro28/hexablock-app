import 'package:material_ui/material_ui.dart';

import '../../theme/app_motion.dart';

/// Brings [child] in once, when it first shows: it fades while it moves up or
/// grows. With «Reducir movimiento» it only fades, in 180 ms. With [arrives]
/// false it is already there.
class HexaEntrance extends StatefulWidget {
  /// [child] coming in after [delay], during [duration].
  const HexaEntrance({
    required this.child,
    required this.duration,
    this.delay = Duration.zero,
    this.curve = Curves.easeOut,
    this.rise = 0,
    this.scaleFrom = 1,
    this.arrives = true,
    super.key,
  });

  /// Whether it comes in, or is there from the start.
  final bool arrives;

  /// What comes in.
  final Widget child;

  /// How long it waits first.
  final Duration delay;

  /// How long it takes.
  final Duration duration;

  /// How it moves.
  final Curve curve;

  /// How far below it starts.
  final double rise;

  /// The size it starts with, out of 1.
  final double scaleFrom;

  @override
  State<HexaEntrance> createState() => _HexaEntranceState();
}

class _HexaEntranceState extends State<HexaEntrance>
    with SingleTickerProviderStateMixin {
  // `preserve`: the fade of «Reducir movimiento» keeps its 180 ms.
  late final _controller = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_controller.status == AnimationStatus.dismissed) {
      _controller
        ..duration = _reduced
            ? AppMotion.reducedFade
            : widget.delay + widget.duration
        ..forward(from: widget.arrives ? 0 : 1);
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
    child: widget.child,
    builder: (context, child) {
      final total = widget.delay + widget.duration;
      final moved = _reduced
          ? _controller.value
          : Interval(
              widget.delay.inMicroseconds / total.inMicroseconds,
              1,
              curve: widget.curve,
            ).transform(_controller.value);
      final left = _reduced ? 0.0 : 1 - moved;
      return Opacity(
        opacity: moved.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, widget.rise * left),
          child: Transform.scale(
            scale: 1 - (1 - widget.scaleFrom) * left,
            child: child,
          ),
        ),
      );
    },
  );
}
