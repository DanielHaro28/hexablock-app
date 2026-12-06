import 'package:hexa_application/hexa_application.dart';

import 'level_mother.dart';

/// Rankings for the tests, built in one place (D-176; Khorikov, p. 45).
///
/// The names are invented (SEC-AGT-09), as in the examples of the contract
/// (`docs/contracts/examples/E-COM-3.*.leaderboard.json`). The game is the
/// fake one of [LevelMother]: this package names no variant (RNF-04).
abstract final class LeaderboardMother {
  /// The game and shape of the rankings of the tests.
  static const game = GameKey(LevelMother.gameId, LevelMother.topology);

  /// The level of the rankings by level of the tests.
  static const levelId = 'lvl-002';

  /// The ranking of [game], or of its [levelId], from [offset].
  static LeaderboardQuery query({String? levelId, int offset = 0}) =>
      LeaderboardQuery(game, levelId: levelId, offset: offset);

  /// The ranking of level [levelId], ordered by moves and then score as in
  /// E-COM-3, with the player's own position [me].
  static LeaderboardPage page({LeaderboardEntry? me}) => LeaderboardPage(
    query: query(levelId: levelId),
    kind: LeaderboardKind.levelByMoves,
    total: 3,
    entries: const [
      LeaderboardEntry(rank: 1, displayName: 'Caro', moves: 10, score: 224),
      LeaderboardEntry(rank: 2, displayName: 'Beto', moves: 12, score: 265),
      LeaderboardEntry(rank: 3, displayName: 'Ana', moves: 12, score: 240),
    ],
    me: me,
  );

  /// The position of Ana in [page], when she is the one signed in.
  static const LeaderboardEntry ana = LeaderboardEntry(
    rank: 3,
    displayName: 'Ana',
    moves: 12,
    score: 240,
  );
}
