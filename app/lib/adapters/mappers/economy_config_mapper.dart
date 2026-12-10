import 'package:hexa_application/hexa_application.dart';

/// Reads the economy configuration from `assets/economy/economy.json`
/// (RN-ECO-11, 14, RN-POD-10, D-274), the same file the API reads.
///
/// Each game has the reward its `kind` names: `levels` pays for every
/// completed level, and may add a number of its definition
/// (`levelField`); `record` pays for the record of each cell shape. An
/// achievement names the `level` (its order) or the `record` it needs. A
/// file without this shape, or with a value the configuration rejects,
/// fails with a [FormatException]: it is a broken build, not a player's
/// problem.
final class EconomyConfigMapper {
  /// The mapper.
  const EconomyConfigMapper();

  /// The configuration in [json].
  EconomyConfig fromJson(Map<String, Object?> json) {
    try {
      return switch (json) {
        {
          'startingGift': final int startingGift,
          'powersPerGame': final int powersPerGame,
          'rewards': final Map<String, Object?> rewards,
          'achievements': final List<Object?> achievements,
        } =>
          EconomyConfig(
            startingGift: startingGift,
            powersPerGame: powersPerGame,
            rewards: {
              for (final MapEntry(:key, :value) in rewards.entries)
                key: _reward(key, value),
            },
            achievements: [
              for (final entry in achievements) _achievement(entry),
            ],
          ),
        _ => throw FormatException('malformed economy configuration', json),
      };
    } on ArgumentError catch (error) {
      throw FormatException('invalid economy configuration: ${error.message}');
    }
  }

  GameReward _reward(String gameId, Object? json) => switch (json) {
    {'kind': 'levels'} && final Map<String, Object?> level => LevelReward(
      perLevel: _optionalInt(level, 'perLevel'),
      perStar: _optionalInt(level, 'perStar'),
      levelField: switch (level['levelField']) {
        final String field => field,
        null => null,
        _ => throw FormatException('malformed levelField of $gameId', json),
      },
      perFieldUnit: _optionalInt(level, 'perFieldUnit'),
    ),
    {'kind': 'record', 'divisor': final int divisor, 'cap': final int cap} =>
      RecordReward(divisor: divisor, cap: cap),
    _ => throw FormatException('malformed reward of $gameId', json),
  };

  Achievement _achievement(Object? json) => switch (json) {
    {
      'gameId': final String gameId,
      'level': final int order,
      'item': final String item,
    } =>
      LevelAchievement(gameId: gameId, order: order, item: item),
    {
      'gameId': final String gameId,
      'record': final int score,
      'item': final String item,
    } =>
      RecordAchievement(gameId: gameId, score: score, item: item),
    _ => throw FormatException('malformed achievement', json),
  };

  int _optionalInt(Map<String, Object?> json, String key) =>
      switch (json[key]) {
        final int value => value,
        null => 0,
        _ => throw FormatException('malformed $key', json),
      };
}
