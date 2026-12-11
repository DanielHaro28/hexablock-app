/// The economy configuration: how much honey the progress earns, which
/// achievements give a free use and how many powers a game allows
/// (RN-ECO-11, RN-ECO-14, RN-POD-10, D-274).
///
/// It names games only by their `gameId`, read from the configuration
/// file, so this layer stays free of variants (RNF-07). The API reads an
/// identical copy of the same file (RN-ECO-11).
library;

/// What the progress of the games of one `gameId` is worth in honey
/// (RN-ECO-11). Its shape matches the shape of the game's progress: a
/// game played by levels has a [LevelReward] and a game with a record has
/// a [RecordReward].
sealed class GameReward {
  const GameReward();
}

/// The honey of each completed level of a game played by levels:
/// [perLevel], plus [perStar] for each star of its best attempt, plus
/// [perFieldUnit] for each unit of the number [levelField] of the level's
/// definition (RN-ECO-11, D-274).
///
/// For example, a level is worth `10 + goals` with `perLevel: 10`,
/// `levelField: 'goals'` and `perFieldUnit: 1`, and `10 + 5 × stars` with
/// `perLevel: 10` and `perStar: 5`.
final class LevelReward extends GameReward {
  /// A reward of [perLevel] per level, [perStar] per star and
  /// [perFieldUnit] per unit of the level's [levelField].
  ///
  /// Throws an [ArgumentError] if a value is negative, or if
  /// [perFieldUnit] is not zero and there is no [levelField] to count.
  LevelReward({
    this.perLevel = 0,
    this.perStar = 0,
    this.levelField,
    this.perFieldUnit = 0,
  }) {
    _checkNotNegative(perLevel, 'perLevel');
    _checkNotNegative(perStar, 'perStar');
    _checkNotNegative(perFieldUnit, 'perFieldUnit');
    if (levelField == null && perFieldUnit != 0) {
      throw ArgumentError.value(
        perFieldUnit,
        'perFieldUnit',
        'needs a levelField to count',
      );
    }
    if (levelField case final field? when field.isEmpty) {
      throw ArgumentError.value(field, 'levelField', 'must not be empty');
    }
  }

  /// Honey for completing a level.
  final int perLevel;

  /// Honey for each star of the level's best attempt.
  final int perStar;

  /// The number in the variant section of the level's definition that is
  /// counted, such as `goals`, or `null` if none is.
  final String? levelField;

  /// Honey for each unit of [levelField].
  final int perFieldUnit;

  @override
  bool operator ==(Object other) =>
      other is LevelReward &&
      other.perLevel == perLevel &&
      other.perStar == perStar &&
      other.levelField == levelField &&
      other.perFieldUnit == perFieldUnit;

  @override
  int get hashCode => Object.hash(perLevel, perStar, levelField, perFieldUnit);

  @override
  String toString() =>
      'LevelReward(perLevel: $perLevel, perStar: $perStar, '
      'levelField: $levelField, perFieldUnit: $perFieldUnit)';
}

/// The honey of a record: ⌊ record / [divisor] ⌋, at most [cap] for each
/// cell shape (RN-ECO-11).
final class RecordReward extends GameReward {
  /// A reward of one jar per [divisor] points, at most [cap].
  ///
  /// Throws an [ArgumentError] if [divisor] is not positive or [cap] is
  /// negative.
  RecordReward({required this.divisor, required this.cap}) {
    if (divisor < 1) {
      throw ArgumentError.value(divisor, 'divisor', 'must be ≥ 1');
    }
    _checkNotNegative(cap, 'cap');
  }

  /// The points that give one jar.
  final int divisor;

  /// The most honey one record gives.
  final int cap;

  @override
  bool operator ==(Object other) =>
      other is RecordReward && other.divisor == divisor && other.cap == cap;

  @override
  int get hashCode => Object.hash(divisor, cap);

  @override
  String toString() => 'RecordReward(divisor: $divisor, cap: $cap)';
}

/// A goal of the progress that gives one free use of [item] once per
/// profile, in any cell shape of [gameId] (RN-ECO-14).
sealed class Achievement {
  /// An achievement of [gameId] that gives one [item].
  ///
  /// Throws an [ArgumentError] if [gameId] or [item] is empty.
  Achievement({required this.gameId, required this.item}) {
    _checkNotEmpty(gameId, 'gameId');
    _checkNotEmpty(item, 'item');
  }

  /// The game whose progress reaches it.
  final String gameId;

  /// What goes into the inventory: the id of a power.
  final String item;
}

/// Completing the level in place [order] of [gameId] (RN-ECO-14).
final class LevelAchievement extends Achievement {
  /// Completing the level in place [order] gives one [item].
  ///
  /// Throws an [ArgumentError] if [order] is not positive.
  LevelAchievement({
    required super.gameId,
    required this.order,
    required super.item,
  }) {
    if (order < 1) throw ArgumentError.value(order, 'order', 'must be ≥ 1');
  }

  /// The place of the level, as in its definition.
  final int order;

  @override
  bool operator ==(Object other) =>
      other is LevelAchievement &&
      other.gameId == gameId &&
      other.order == order &&
      other.item == item;

  @override
  int get hashCode => Object.hash(gameId, order, item);

  @override
  String toString() => 'LevelAchievement($gameId, order: $order, $item)';
}

/// A record of at least [score] in [gameId] (RN-ECO-14).
final class RecordAchievement extends Achievement {
  /// A record of at least [score] gives one [item].
  ///
  /// Throws an [ArgumentError] if [score] is not positive.
  RecordAchievement({
    required super.gameId,
    required this.score,
    required super.item,
  }) {
    if (score < 1) throw ArgumentError.value(score, 'score', 'must be ≥ 1');
  }

  /// The record that reaches it.
  final int score;

  @override
  bool operator ==(Object other) =>
      other is RecordAchievement &&
      other.gameId == gameId &&
      other.score == score &&
      other.item == item;

  @override
  int get hashCode => Object.hash(gameId, score, item);

  @override
  String toString() => 'RecordAchievement($gameId, score: $score, $item)';
}

/// The economy of the suite, read from its configuration file
/// (RN-COM-04): the starting gift, the reward of each game, the
/// achievements and the most powers a game allows.
final class EconomyConfig {
  /// A configuration with [startingGift] jars to start, the [rewards] of
  /// each `gameId`, the [achievements] and [powersPerGame].
  ///
  /// Throws an [ArgumentError] if [startingGift] is negative or
  /// [powersPerGame] is not positive.
  EconomyConfig({
    required this.startingGift,
    required Map<String, GameReward> rewards,
    required List<Achievement> achievements,
    required this.powersPerGame,
  }) : rewards = Map.unmodifiable(rewards),
       achievements = List.unmodifiable(achievements) {
    _checkNotNegative(startingGift, 'startingGift');
    if (powersPerGame < 1) {
      throw ArgumentError.value(powersPerGame, 'powersPerGame', 'must be ≥ 1');
    }
  }

  /// The honey every profile starts with (RN-ECO-11).
  final int startingGift;

  /// The reward of each `gameId`; a game that is not here earns nothing.
  final Map<String, GameReward> rewards;

  /// The achievements that give a free use (RN-ECO-14).
  final List<Achievement> achievements;

  /// The most powers a game allows, adding up all its powers (RN-POD-10).
  final int powersPerGame;
}

void _checkNotNegative(int value, String name) {
  if (value < 0) throw ArgumentError.value(value, name, 'must be ≥ 0');
}

void _checkNotEmpty(String value, String name) {
  if (value.isEmpty) {
    throw ArgumentError.value(value, name, 'must not be empty');
  }
}
