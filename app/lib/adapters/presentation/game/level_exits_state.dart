/// Presentation state of the level exits around a level-based game (D-228,
/// T-37).
sealed class LevelExitsState {
  const LevelExitsState();
}

/// The catalog is still being read to resolve the next level.
final class LevelExitsLoading extends LevelExitsState {
  /// Exits are not settled yet.
  const LevelExitsLoading();

  @override
  bool operator ==(Object other) => other is LevelExitsLoading;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Another level follows the current one in catalog order.
final class LevelExitsNextAvailable extends LevelExitsState {
  /// The next level [nextLevelId].
  const LevelExitsNextAvailable(this.nextLevelId);

  /// The id of the next level.
  final String nextLevelId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LevelExitsNextAvailable && nextLevelId == other.nextLevelId;

  @override
  int get hashCode => nextLevelId.hashCode;
}

/// The current level is confirmed as the last one in the catalog.
final class LevelExitsLastLevel extends LevelExitsState {
  /// No level follows the current one.
  const LevelExitsLastLevel();

  @override
  bool operator ==(Object other) => other is LevelExitsLastLevel;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// The current level id was not found in the catalog.
final class LevelExitsLevelMissing extends LevelExitsState {
  /// The current level is missing from the catalog.
  const LevelExitsLevelMissing();

  @override
  bool operator ==(Object other) => other is LevelExitsLevelMissing;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Reading the catalog failed; the victory falls back to all levels (D-228).
final class LevelExitsCatalogError extends LevelExitsState {
  /// Catalog could not be read.
  const LevelExitsCatalogError();

  @override
  bool operator ==(Object other) => other is LevelExitsCatalogError;

  @override
  int get hashCode => runtimeType.hashCode;
}
