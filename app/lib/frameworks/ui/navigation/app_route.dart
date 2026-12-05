/// The screens of the app and what each one needs to open (D-149).
///
/// A closed set: the composition root builds each one with an exhaustive
/// `switch`, so a new screen that is not built does not compile. Pause,
/// victory, defeat and leave are sheets over the game, not routes.
sealed class AppRoute {
  const AppRoute();
}

/// The home screen, the first one (NAV-01).
final class HomeRoute extends AppRoute {
  /// The home screen.
  const HomeRoute();

  @override
  bool operator ==(Object other) => other is HomeRoute;

  @override
  int get hashCode => (HomeRoute).hashCode;
}

/// A new game of [gameId]: on the level [levelId] for a game played by
/// levels, without one for the rest (RN-COM-02).
final class GameRoute extends AppRoute {
  /// A new game of [gameId], on [levelId] if it is played by levels.
  const GameRoute(this.gameId, {this.levelId});

  /// The `gameId` of the contract.
  final String gameId;

  /// The chosen level, or `null` for a game without levels.
  final String? levelId;

  @override
  bool operator ==(Object other) =>
      other is GameRoute && other.gameId == gameId && other.levelId == levelId;

  @override
  int get hashCode => Object.hash(gameId, levelId);
}

/// The level selection of [gameId], for a game with levels (RN-COM-02).
final class LevelSelectRoute extends AppRoute {
  /// The levels of [gameId].
  const LevelSelectRoute(this.gameId);

  /// The `gameId` of the contract.
  final String gameId;

  @override
  bool operator ==(Object other) =>
      other is LevelSelectRoute && other.gameId == gameId;

  @override
  int get hashCode => gameId.hashCode;
}

/// The settings: the language (NAV-03); sound and the account arrive with
/// NAV-02 and NAV-06.
final class SettingsRoute extends AppRoute {
  /// The settings.
  const SettingsRoute();

  @override
  bool operator ==(Object other) => other is SettingsRoute;

  @override
  int get hashCode => (SettingsRoute).hashCode;
}
