import 'dart:convert';
import 'dart:io';

/// Pages of a ranking as the API writes them, built in one place (D-176;
/// Khorikov, p. 45): the examples of `docs/contracts/examples/` (D-23) and
/// versions of them that do not follow the contract.
///
/// Each method gives a new map, so a test can change it without touching
/// another one. The files are read from the folder the tests run in, `app/`.
abstract final class LeaderboardJsonMother {
  static const _examples = '../docs/contracts/examples';

  /// The ranking of level `sort-any-002` of Hexa Sort on hexagons, by
  /// moves and then score (E-COM-3, RN-COM-103), from [offset] (the first
  /// page by default).
  static Map<String, Object?> sortLevel({int offset = 0}) =>
      _read('$_examples/E-COM-3.sort-level.leaderboard.json')
        ..['offset'] = offset;

  /// The ranking of Hexa Sort on hexagons without a level, by completed
  /// levels (RN-COM-104): the players of [sortLevel], with no stars.
  static Map<String, Object?> sortGlobal() => _global(
    sortLevel(),
    (entry) => {'completedLevels': 30 - (entry['rank']! as int)},
  );

  /// The ranking of Hexa Fit on hexagons without a level, by completed
  /// levels and then total stars (RN-COM-104): the players of [fitLevel].
  static Map<String, Object?> fitGlobal() => _global(
    fitLevel(),
    (entry) => {
      'completedLevels': 30 - (entry['rank']! as int),
      'totalStars': 80 - (entry['rank']! as int),
    },
  );

  /// The ranking of Hexa Lines on hexagons, by best score (RN-COM-101): the
  /// players of [sortLevel], each with a score.
  static Map<String, Object?> linesHighScore() {
    final json = _global(
      sortLevel(),
      (entry) => {'score': 5000 - 100 * (entry['rank']! as int)},
    );
    return json
      ..['gameId'] = 'hexa-lines'
      ..['kind'] = 'highScore';
  }

  /// [json] as the ranking of its game without a level: the same players,
  /// with the metrics [metricsOf] gives each entry, and no position of the
  /// player.
  static Map<String, Object?> _global(
    Map<String, Object?> json,
    Map<String, Object?> Function(Map<String, Object?> entry) metricsOf,
  ) => json
    ..['levelId'] = null
    ..['kind'] = 'levelsGlobal'
    ..['me'] = null
    ..['entries'] = [
      for (final entry
          in (json['entries']! as List<Object?>).cast<Map<String, Object?>>())
        {
          'rank': entry['rank'],
          'displayName': entry['displayName'],
          ...metricsOf(entry),
        },
    ];

  /// The ranking of level `fit-hex-003` of Hexa Fit on hexagons, by stars,
  /// time and moves (E-COM-3, RN-COM-102).
  static Map<String, Object?> fitLevel() =>
      _read('$_examples/E-COM-3.fit-level.leaderboard.json');

  /// [sortLevel] with the player's own position, the third one
  /// (RN-COM-106).
  static Map<String, Object?> sortLevelWithMe() {
    final json = sortLevel();
    json['me'] = (json['entries']! as List<Object?>).last;
    return json;
  }

  /// [sortLevel] where Ana and Beto tie in moves and score, and the server
  /// puts Ana first because she got there earlier (RN-COM-105), a time the
  /// page does not carry.
  static Map<String, Object?> sortLevelTiedByTime() {
    final json = sortLevel();
    final [caro, beto, ana] = (json['entries']! as List<Object?>)
        .cast<Map<String, Object?>>();
    json['entries'] = [
      caro,
      {...ana, 'rank': 2, 'score': beto['score']},
      {...beto, 'rank': 3},
    ];
    return json;
  }

  /// [sortLevel] with its first entry changed by [change].
  static Map<String, Object?> sortLevelWithFirstEntry(
    void Function(Map<String, Object?> entry) change,
  ) {
    final json = sortLevel();
    change((json['entries']! as List<Object?>).first! as Map<String, Object?>);
    return json;
  }

  static Map<String, Object?> _read(String path) =>
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
}
