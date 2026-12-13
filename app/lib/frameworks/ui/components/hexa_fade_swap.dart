import 'package:material_ui/material_ui.dart';

/// Shows [child], and when its key changes, fades the previous one out on top
/// of it. It keeps the time it is given with «Reducir movimiento», which only
/// takes away movement, not fades.
class HexaFadeSwap extends StatefulWidget {
  /// Shows [child], which needs a key.
  const HexaFadeSwap({
    required this.child,
    required this.duration,
    this.curve = Curves.easeInOut,
    this.fadesIn = true,
    super.key,
  });

  /// What shows now.
  final Widget child;

  /// How long the change takes.
  final Duration duration;

  /// How it fades.
  final Curve curve;

  /// Whether the new child fades in too, or is already there under the old.
  final bool fadesIn;

  @override
  State<HexaFadeSwap> createState() => _HexaFadeSwapState();
}

class _HexaFadeSwapState extends State<HexaFadeSwap>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_dropTheOld);
  Widget? _old;

  void _dropTheOld(AnimationStatus status) {
    if (status == AnimationStatus.completed) setState(() => _old = null);
  }

  @override
  void didUpdateWidget(HexaFadeSwap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.child.key == widget.child.key) return;
    _old = oldWidget.child;
    _controller
      ..duration = widget.duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = CurveTween(curve: widget.curve).animate(_controller);
    final old = _old;
    return Stack(
      // Not directional: at the root of the app there is no text direction.
      alignment: Alignment.center,
      fit: StackFit.expand,
      children: [
        _slot(
          widget.child,
          widget.fadesIn ? shown : kAlwaysCompleteAnimation,
          isLeaving: false,
        ),
        if (old != null) _slot(old, ReverseAnimation(shown), isLeaving: true),
      ],
    );
  }

  /// The same tree for a child while it shows and while it leaves, so it
  /// keeps its state.
  Widget _slot(
    Widget child,
    Animation<double> opacity, {
    required bool isLeaving,
  }) => KeyedSubtree(
    // Its own key: the child keeps the one that says which screen it is.
    key: ValueKey(('fade-swap', child.key)),
    // Over what is already there, the one that leaves takes the taps, so
    // they do not reach a screen that cannot be seen yet. In a cross-fade
    // they go to the new one.
    child: AbsorbPointer(
      absorbing: isLeaving && !widget.fadesIn,
      child: IgnorePointer(
        ignoring: isLeaving,
        child: ExcludeSemantics(
          excluding: isLeaving,
          child: FadeTransition(opacity: opacity, child: child),
        ),
      ),
    ),
  );
}
