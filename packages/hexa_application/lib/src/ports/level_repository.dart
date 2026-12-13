import '../game_keys.dart';
import '../level.dart';
import 'level_source.dart';

/// The levels of a variant as a download needs them (ARQ-03 §4): what
/// [ILevelSource] reads, plus where a download keeps the levels and the
/// cursor it got (D-48, D-201). Only the download depends on it (#369).
abstract interface class ILevelRepository implements ILevelSource {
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
