import 'package:hexa_application/hexa_application.dart';

/// Holds the level catalog snapshot loaded by `StartGameUseCase.forLevels` so
/// `LevelExitsCubit` can resolve the next level without a second repository
/// read when opening a new game (D-228, T-37).
final class LevelCatalogHandoff {
  final Map<GameKey, List<LevelDefinition>> _catalogs = {};

  /// Records the [catalog] loaded for [game] on `StartNew`, or clears any
  /// stale entry when [catalog] is `null` (e.g. `ContinueSaved`).
  void record(GameKey game, List<LevelDefinition>? catalog) {
    if (catalog == null) {
      _catalogs.remove(game);
      return;
    }
    _catalogs[game] = catalog;
  }

  /// Takes and removes the recorded catalog for [game], or returns `null` if
  /// none was recorded (e.g. `ContinueSaved`).
  List<LevelDefinition>? take(GameKey game) => _catalogs.remove(game);
}
