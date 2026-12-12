import 'package:hexablock_app/frameworks/ui/screens/home/home_game.dart';

/// Home cards the app does not have, built in one place (D-176, #373).
abstract final class HomeGameMother {
  /// The `gameId` of the fifth game, which only the tests have.
  static const fifthGameId = 'hexa-fill';

  /// The name its card shows.
  static const fifthTitle = 'Hexa Fill';

  /// The card of the fifth game, played by levels if [byLevels]. It borrows
  /// the artwork and the color of Hexa Lines, since it has none of its own.
  static HomeGame fifth({bool byLevels = false}) => HomeGame(
    gameId: fifthGameId,
    byLevels: byLevels,
    artwork: 'assets/games/hexa-lines.svg',
    titleOf: (_) => fifthTitle,
    descriptionOf: (_) => fifthTitle,
    colorOf: (colors) => colors.gameLines,
  );
}
