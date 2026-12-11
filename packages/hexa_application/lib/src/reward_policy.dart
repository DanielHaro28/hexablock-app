/// The honey the progress earns: a pure function of the consolidated
/// progress, the level definitions and the economy configuration
/// (RN-ECO-10 to 14, D-262, D-274).
library;

import 'economy.dart';
import 'game_keys.dart';
import 'level.dart';
import 'progress.dart';

/// What the progress of a profile earns: the [earned] honey and the free
/// uses of the achievements reached, by power ([gifts], RN-ECO-14).
final class Earnings {
  /// [earned] jars and the [gifts] of the achievements.
  Earnings(this.earned, Map<String, int> gifts)
    : gifts = Map.unmodifiable(gifts);

  /// The honey earned (RN-ECO-10).
  final int earned;

  /// How many free uses of each power the achievements give.
  final Map<String, int> gifts;

  @override
  bool operator ==(Object other) =>
      other is Earnings &&
      other.earned == earned &&
      other.gifts.length == gifts.length &&
      gifts.entries.every((entry) => other.gifts[entry.key] == entry.value);

  @override
  int get hashCode => Object.hash(
    earned,
    Object.hashAllUnordered(
      gifts.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );

  @override
  String toString() => 'Earnings($earned, $gifts)';
}

/// Adds up the reward table over every game and cell shape of a profile
/// (RN-ECO-10, 11) and finds the achievements it reached (RN-ECO-14).
///
/// It uses the progress with or without powers, the one of RN-COM-80
/// (RN-ECO-13), and since that progress only improves, the honey only
/// goes up (RN-ECO-12). The API computes the same with an identical copy
/// of the configuration, tested with the same examples (E-ECO-1, E-ECO-4,
/// E-ECO-5, ECO-03).
abstract final class RewardPolicy {
  /// What [progress] earns with [config]. [levels] are the definitions of
  /// the levels played: a level reward reads its number from them, and a
  /// level achievement its place (D-274).
  ///
  /// The number [LevelReward.levelField] counts only when it is a
  /// positive integer; otherwise it adds 0. A completed level whose
  /// definition is not in [levels] earns only its level and star parts,
  /// and does not reach a level achievement; the server, which has every
  /// level, corrects both when it syncs (RN-ECO-31).
  ///
  /// Throws an [ArgumentError] if the shape of a game's progress does not
  /// match its reward in [config]: the configuration is wrong.
  static Earnings of(
    Map<GameKey, VariantProgress> progress, {
    required Iterable<LevelDefinition> levels,
    required EconomyConfig config,
  }) {
    final definitions = {
      for (final level in levels) (level.gameId, level.id): level,
    };
    var earned = config.startingGift;
    for (final MapEntry(key: game, value: played) in progress.entries) {
      earned += switch ((config.rewards[game.gameId], played)) {
        (null, _) => 0,
        (final LevelReward reward, final LevelsProgress played) => _levelsHoney(
          reward,
          played,
          game.gameId,
          definitions,
        ),
        (final RecordReward reward, final HighScoreProgress record) =>
          _recordHoney(reward, record),
        (final reward?, _) => throw ArgumentError.value(
          config,
          'config',
          'gives $game a $reward, which does not match its '
              '${played.runtimeType}',
        ),
      };
    }
    final gifts = <String, int>{};
    for (final achievement in config.achievements) {
      if (_reached(achievement, progress, definitions)) {
        gifts.update(achievement.item, (units) => units + 1, ifAbsent: () => 1);
      }
    }
    return Earnings(earned, gifts);
  }

  static int _levelsHoney(
    LevelReward reward,
    LevelsProgress played,
    String gameId,
    Map<(String, String), LevelDefinition> definitions,
  ) {
    var honey = 0;
    for (final MapEntry(key: levelId, value: attempt)
        in played.levels.entries) {
      final units = switch ((
        reward.levelField,
        definitions[(gameId, levelId)],
      )) {
        (final field?, final definition?) =>
          switch (definition.variant[field]) {
            final int value when value > 0 => value,
            _ => 0,
          },
        _ => 0,
      };
      honey +=
          reward.perLevel +
          reward.perStar * (attempt.stars ?? 0) +
          reward.perFieldUnit * units;
    }
    return honey;
  }

  static int _recordHoney(RecordReward reward, HighScoreProgress record) {
    final honey = record.score ~/ reward.divisor;
    return honey < reward.cap ? honey : reward.cap;
  }

  /// Whether some cell shape of the achievement's game reached it: each
  /// achievement counts once per profile (RN-ECO-14).
  static bool _reached(
    Achievement achievement,
    Map<GameKey, VariantProgress> progress,
    Map<(String, String), LevelDefinition> definitions,
  ) => progress.entries.any(
    (entry) =>
        entry.key.gameId == achievement.gameId &&
        switch ((achievement, entry.value)) {
          (final LevelAchievement goal, final LevelsProgress played) =>
            played.levels.keys.any(
              (levelId) =>
                  definitions[(goal.gameId, levelId)]?.order == goal.order,
            ),
          (final RecordAchievement goal, final HighScoreProgress record) =>
            record.score >= goal.score,
          _ => false,
        },
  );
}
