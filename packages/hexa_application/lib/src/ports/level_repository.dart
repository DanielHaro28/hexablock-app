import '../game_keys.dart';
import '../level.dart';

/// Where the levels of a variant come from (ARQ-03 §4): the ones bundled
/// in the app and the ones downloaded before (LVL-01), and where a download
/// keeps the levels and the cursor it got (D-48, D-201).
///
/// Both lists have only the levels of the cell shape of the key, and the
/// ones of topology `any` (RN-COM-75), each already checked against the
/// contract (SEC-MOB-06).
abstract interface class ILevelRepository {
  /// The levels of [game] bundled in the app.
  Future<List<LevelDefinition>> bundled(GameKey game);

  /// The levels of [game] downloaded before; empty if there are none.
  Future<List<LevelDefinition>> downloaded(GameKey game);

  /// The cursor the server gave the last download of [game], or `null` if
  /// it never downloaded (RN-COM-77).
  Future<String?> cursor(GameKey game);

  /// Keeps [levels], downloaded for [game], and the [cursor] that comes
  /// after them, in one transaction (ARQ-04 §5): a download cut halfway
  /// goes on from the last page it kept, with no gaps. A level replaces
  /// the downloaded one of the same game with the same id (D-202).
  Future<void> store(
    GameKey game,
    List<LevelDefinition> levels, {
    required String cursor,
  });
}
