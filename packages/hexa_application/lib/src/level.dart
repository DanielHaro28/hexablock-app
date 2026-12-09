/// The levels of the variants played by levels, as the use cases see them
/// (ARQ-03 §3, D-185, RN-COM-70).
library;

import 'game_keys.dart';

/// A level as the contract writes it (RN-COM-70, D-47): the common part
/// that every variant shares, and its [variant] section as plain data
/// (D-185).
///
/// The use cases never read [variant]: they only list, order and find the
/// levels (RNF-07). The module of the variant turns the section into its
/// own level with its builder, which validates it (RN-COM-71, ARQ-02 §11).
/// The same data is what a downloaded level keeps on the device (LVL-01).
final class LevelDefinition {
  /// The level [id] of [gameId] for [topology], in place [order], at
  /// [version], called [name] in each language, with its [variant] section.
  ///
  /// Throws an [ArgumentError] if [id] is empty or [order] or [version] is
  /// below 1: the mapper checks the contract first (SEC-MOB-06), so that is
  /// a programming error.
  LevelDefinition({
    required this.id,
    required this.gameId,
    required this.topology,
    required this.order,
    required this.version,
    required Map<String, String> name,
    required Map<String, Object?> variant,
  }) : name = Map.unmodifiable(name),
       variant = Map.unmodifiable(variant) {
    if (id.isEmpty) throw ArgumentError.value(id, 'id', 'must not be empty');
    if (order < 1) throw ArgumentError.value(order, 'order', 'must be ≥ 1');
    if (version < 1) {
      throw ArgumentError.value(version, 'version', 'must be ≥ 1');
    }
  }

  /// The topology of a level played on every cell shape (RN-COM-75).
  static const anyTopology = 'any';

  /// The readable id that never changes, `<game>-<topology>-<nnn>` (D-47).
  final String id;

  /// The `gameId` of the variant played by levels.
  final String gameId;

  /// The topology id of the level, or `any` for a level played on every
  /// cell shape (RN-COM-75).
  final String topology;

  /// Its place in the list of its variant (RN-COM-72), from 1.
  final int order;

  /// Its version: a newer one replaces it (RN-COM-72, 77).
  final int version;

  /// Its name in each language, by language code (`es`, `en`).
  final Map<String, String> name;

  /// The section of its variant, as decoded from JSON (D-185).
  final Map<String, Object?> variant;

  /// Whether it is a level of the game of [game] played on its cell shape,
  /// or on any shape (RN-COM-75).
  bool isFor(GameKey game) =>
      gameId == game.gameId &&
      (topology == game.topologyId || topology == anyTopology);

  @override
  String toString() => 'LevelDefinition($id, v$version, order $order)';
}

/// The levels of [bundled] and [downloaded] in one list ordered by `order`
/// (RN-COM-72): of two levels with the same id, the one with the higher
/// version stays; with the same version, the bundled one (RN-COM-72 does
/// not say, and the bundled one needs no download). Levels with the same
/// order keep the order of their ids.
List<LevelDefinition> joinLevels(
  Iterable<LevelDefinition> bundled,
  Iterable<LevelDefinition> downloaded,
) {
  final byId = <String, LevelDefinition>{};
  for (final level in [...bundled, ...downloaded]) {
    final kept = byId[level.id];
    if (kept == null || level.version > kept.version) byId[level.id] = level;
  }
  return List.unmodifiable(
    byId.values.toList()..sort((a, b) {
      final byOrder = a.order.compareTo(b.order);
      return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
    }),
  );
}

/// Where a level stands for the active profile (RN-HS-72, RN-HF-72).
enum LevelStatus {
  /// It cannot be opened yet (RN-COM-73).
  locked,

  /// It can be played.
  available,

  /// The profile already completed it (RN-COM-74).
  completed,
}

/// A level in the list of the level selection: the level, its [status],
/// the level that opens it if it is locked and, if it is completed in a
/// variant that gives them, the stars of its best attempt.
final class LevelSummary {
  /// The [level] with its [status], opened by [unlockedBy] if it is
  /// locked, with the [stars] of its best attempt if it is completed.
  const LevelSummary(this.level, this.status, {this.unlockedBy, this.stars})
    : assert(
        (status == LevelStatus.locked) == (unlockedBy != null),
        'only a locked level has the level that opens it',
      ),
      assert(
        stars == null || status == LevelStatus.completed,
        'only a completed level has stars',
      );

  /// The level.
  final LevelDefinition level;

  /// Where it stands for the active profile.
  final LevelStatus status;

  /// The level that opens this one when it is completed (RN-COM-73), or
  /// `null` if this one is not locked.
  final LevelDefinition? unlockedBy;

  /// The most stars a level gives: for finishing, for the moves and for the
  /// time (RN-HF-60 to 62).
  static const maxStars = 3;

  /// The stars of the best attempt (RN-HF-71, 72), or `null` if the level
  /// is not completed or its variant gives no stars.
  final int? stars;

  @override
  String toString() => 'LevelSummary(${level.id}, ${status.name})';
}
