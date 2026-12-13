import 'package:flutter/widgets.dart';

/// Where the player can go from the end of a game, given by the screen
/// that opened it (PRG-01, D-228).
///
/// The game screen knows no route and no variant: the composition root
/// puts this above it with what the route allows. A game played by levels
/// gets [toLevels] and [toRetryLevel], and [toNextLevel] unless it is the
/// last level; a game without levels gets none of them. Every game opened
/// from the home screen gets [toMenu]. Without it above, the screen offers
/// no way out but what its presenter does (keep playing, a new game).
final class GameExits extends InheritedWidget {
  /// The ways out of the game under [child].
  const GameExits({
    required super.child,
    this.forLevel,
    this.toNextLevel,
    this.toLevels,
    this.toRetryLevel,
    this.toMenu,
    this.toSignIn,
    this.toShop,
    this.isLastLevel = false,
    super.key,
  });

  /// Supplies the exits for the level of a ready session. A saved game's
  /// level is known only after it has been restored (RN-COM-34).
  final Widget Function(String levelId, Widget child)? forLevel;

  /// Opens the next level straight away, or `null` on the last level and
  /// on a game without levels.
  final VoidCallback? toNextLevel;

  /// Goes back to the level selection of the game, or `null` for a game
  /// without levels.
  final VoidCallback? toLevels;

  /// Starts the same level again, or `null` for a game without levels.
  final VoidCallback? toRetryLevel;

  /// Goes back to the home screen, or `null` if the screen offers none.
  final VoidCallback? toMenu;

  /// Opens the account screen to sign in without leaving the game (RN-COM-87).
  final Future<void> Function()? toSignIn;

  /// Opens the shop without leaving the game (RN-POD-11).
  final Future<void> Function()? toShop;

  /// Whether the current level is confirmed as the last one in the catalog.
  final bool isLastLevel;

  /// The ways out above [context], or `null` if there are none.
  static GameExits? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameExits>();

  @override
  bool updateShouldNotify(GameExits oldWidget) =>
      forLevel != oldWidget.forLevel ||
      toNextLevel != oldWidget.toNextLevel ||
      toLevels != oldWidget.toLevels ||
      toRetryLevel != oldWidget.toRetryLevel ||
      toMenu != oldWidget.toMenu ||
      toSignIn != oldWidget.toSignIn ||
      toShop != oldWidget.toShop ||
      isLastLevel != oldWidget.isLastLevel;
}
