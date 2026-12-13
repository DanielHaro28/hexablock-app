/// What the contract says about the levels of one game played by levels
/// (RN-COM-70, 75): the prefix of their ids (`levelId` of
/// `common.schema.json`) and whether one may be for any cell shape (the
/// `allOf` of `level.schema.json`).
///
/// Each variant played by levels declares its own in its module, so the
/// common `LevelMapper` lists no game (D-282).
final class LevelFamily {
  /// The levels whose ids start with [idPrefix], such as `sort` in
  /// `sort-hex-007`, and may be for `any` cell shape if [anyTopology]: each
  /// game says it, since the contract only allows it to some (RN-COM-75).
  const LevelFamily(this.idPrefix, {required this.anyTopology});

  /// The first part of the id of each level of the game.
  final String idPrefix;

  /// Whether a level of the game may be for any cell shape (RN-COM-75):
  /// not in Hexa Fit, whose figure is drawn in cells.
  final bool anyTopology;
}

/// The [LevelFamily] of a `gameId`, or `null` if no game played by levels
/// is registered with it.
typedef LevelFamilyOf = LevelFamily? Function(String gameId);
