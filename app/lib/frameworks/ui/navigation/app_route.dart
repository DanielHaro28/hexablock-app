import '../../../adapters/presentation/account/account_state.dart';

/// The screens of the app and what each one needs to open (D-149).
///
/// A closed set: the composition root builds each one with an exhaustive
/// `switch`, so a new screen that is not built does not compile. Pause,
/// victory, defeat and leave are sheets over the game, not routes.
sealed class AppRoute {
  const AppRoute();
}

/// What a screen may tell the one that opened it when it closes.
enum RouteResult {
  /// The saved game could not be opened, so it was discarded (D-222).
  savedGameUnreadable,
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

/// A game of [gameId]. A new one is on the level [levelId] for a game
/// played by levels, without one for the rest (RN-COM-02); with [resume] it
/// is the saved one (RN-COM-34).
final class GameRoute extends AppRoute {
  /// A new game of [gameId], on [levelId] if it is played by levels, or the
  /// saved one with [resume].
  const GameRoute(
    this.gameId, {
    this.levelId,
    this.resume = false,
    this.hasLevelSelection = false,
  });

  /// The `gameId` of the contract.
  final String gameId;

  /// The chosen level, absent for saved games and games without levels.
  final String? levelId;

  /// Whether the level selection is under this game, including after
  /// replacing it to replay or advance (D-228).
  final bool hasLevelSelection;

  /// Whether the saved game is continued.
  final bool resume;

  @override
  bool operator ==(Object other) =>
      other is GameRoute &&
      other.gameId == gameId &&
      other.levelId == levelId &&
      other.resume == resume &&
      other.hasLevelSelection == hasLevelSelection;

  @override
  int get hashCode => Object.hash(gameId, levelId, resume, hasLevelSelection);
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

/// The settings: sound (NAV-02), language (NAV-03), cell shape (NAV-08) and
/// account (NAV-06).
final class SettingsRoute extends AppRoute {
  /// The settings.
  const SettingsRoute();

  @override
  bool operator ==(Object other) => other is SettingsRoute;

  @override
  int get hashCode => (SettingsRoute).hashCode;
}

/// The leaderboard of every game (NAV-07).
final class LeaderboardRoute extends AppRoute {
  /// The leaderboard.
  const LeaderboardRoute();

  @override
  bool operator ==(Object other) => other is LeaderboardRoute;

  @override
  int get hashCode => (LeaderboardRoute).hashCode;
}

/// The shop (TND-01). With [canSpend] false, nothing can be bought, as when
/// playing without saving (RN-ECO-37).
final class ShopRoute extends AppRoute {
  /// The shop.
  const ShopRoute({this.canSpend = true});

  /// Whether the spend can be written.
  final bool canSpend;

  @override
  bool operator ==(Object other) =>
      other is ShopRoute && other.canSpend == canSpend;

  @override
  int get hashCode => Object.hash(ShopRoute, canSpend);
}

/// The account screen: sign in (API-02) or create an account (API-01).
final class AccountRoute extends AppRoute {
  /// The account screen, open on the tab [mode].
  const AccountRoute({this.mode = AccountMode.signIn});

  /// The tab it opens on.
  final AccountMode mode;

  @override
  bool operator ==(Object other) => other is AccountRoute && other.mode == mode;

  @override
  int get hashCode => Object.hash(AccountRoute, mode);
}
