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
  /// moves and then score (E-COM-3, RN-COM-103).
  static Map<String, Object?> sortLevel() =>
      _read('$_examples/E-COM-3.sort-level.leaderboard.json');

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
