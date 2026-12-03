import '../game_keys.dart';
import '../level.dart';

/// Where the levels of a variant come from (ARQ-03 §4): the ones bundled
/// in the app and the ones downloaded before (LVL-01).
///
/// Both lists have only the levels of the cell shape of the key, and the
/// ones of topology `any` (RN-COM-75), each already checked against the
/// contract (SEC-MOB-06). Saving downloaded levels (`store`) comes with
/// LVL-01.
abstract interface class ILevelRepository {
  /// The levels of [game] bundled in the app.
  Future<List<LevelDefinition>> bundled(GameKey game);

  /// The levels of [game] downloaded before; empty if there are none.
  Future<List<LevelDefinition>> downloaded(GameKey game);
}
