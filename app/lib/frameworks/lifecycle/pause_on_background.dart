import 'package:flutter/widgets.dart';

/// Calls [onBackground] when the app stops being visible, so the game in
/// progress pauses itself (RN-COM-32, ARQ-03 §6).
final class PauseOnBackground extends StatefulWidget {
  /// Watches the app while [child] is on screen.
  const PauseOnBackground({
    required this.onBackground,
    required this.child,
    super.key,
  });

  /// What to do each time the app is hidden.
  final VoidCallback onBackground;

  /// The screen being watched.
  final Widget child;

  @override
  State<PauseOnBackground> createState() => _PauseOnBackgroundState();
}

class _PauseOnBackgroundState extends State<PauseOnBackground>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `hidden` comes on the way to the background on every platform. It
    // comes again on the way back, where pausing a paused game does nothing
    // new.
    if (state == AppLifecycleState.hidden) widget.onBackground();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
