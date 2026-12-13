import '../game_keys.dart';
import '../level.dart';

/// Where the levels of a game are read from (ARQ-03 §4): the ones bundled
/// in the app and the ones downloaded before (LVL-01).
///
/// Starting a game, the level list, the next level and the wallet only read
/// levels, so they depend on this and not on the commands of a download
/// (#369, interface segregation).
///
/// Both lists have only the levels of the game and cell shape of the key,
/// and the ones of topology `any` (RN-COM-75), each already checked against
/// the contract (SEC-MOB-06).
abstract interface class ILevelSource {
  /// The levels of [game] bundled in the app.
  Future<List<LevelDefinition>> bundled(GameKey game);

  /// The levels of [game] downloaded before; empty if there are none.
  Future<List<LevelDefinition>> downloaded(GameKey game);
}
