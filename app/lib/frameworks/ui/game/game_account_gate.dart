import 'package:flutter/widgets.dart';

import '../../theme/hexa_colors.dart';
import 'game_exits.dart';

/// Hides the board and removes its controls, including its Back handler,
/// until the original player returns from Account (D-243).
final class GameAccountGate extends StatefulWidget {
  /// Keeps the presenter above the gate alive while the board is hidden.
  const GameAccountGate({
    required this.pause,
    required this.canReturn,
    required this.child,
    super.key,
  });

  /// Saves the game before leaving it unattended.
  final Future<void> Function() pause;

  /// Whether the active profile still owns the game.
  final Future<bool> Function() canReturn;

  /// The game, including its pause and exit controls.
  final Widget child;

  /// Opens Account from the expired-session notice.
  static Future<void> open(BuildContext context) =>
      context.findAncestorStateOfType<_GameAccountGateState>()!._open();

  @override
  State<GameAccountGate> createState() => _GameAccountGateState();
}

final class _GameAccountGateState extends State<GameAccountGate> {
  bool _hidden = false;

  Future<void> _open() async {
    if (_hidden) return;
    final exits = GameExits.maybeOf(context);
    final signIn = exits?.toSignIn;
    if (signIn == null) return;
    setState(() => _hidden = true);
    final paused = widget.pause();
    await signIn();
    await paused;
    if (!mounted) return;
    final allowed = await widget.canReturn();
    if (!mounted) return;
    if (allowed) {
      setState(() => _hidden = false);
    } else {
      // Disposing the screen preserves the save. Explicit leave deletes it.
      exits?.toMenu?.call();
    }
  }

  @override
  Widget build(BuildContext context) => _hidden
      ? PopScope(
          canPop: false,
          child: ColoredBox(color: HexaColors.of(context).bg),
        )
      : widget.child;
}
