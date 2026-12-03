import 'dart:convert';
import 'dart:io';

/// Levels as the contract writes them, built in one place (D-176;
/// Khorikov, p. 45): the examples of `docs/contracts/examples/` (D-23) and
/// the broken versions of them that the mappers must refuse (RN-COM-71,
/// SEC-MOB-06).
///
/// Each broken version changes one thing of an example, so a test shows
/// that the mapper refuses that thing and not another. Each method gives a
/// new map, so a test can change it without touching another one. The
/// files are read from the folder the tests run in, `app/`.
abstract final class LevelJsonMother {
  static const _examples = '../docs/contracts/examples';

  /// `sort-any-001`: a level of Hexa Sort for any cell shape, without
  /// initial stacks.
  static Map<String, Object?> sortAny001() =>
      _read('$_examples/sort-any-001.level.json');

  /// `sort-hex-007`: a level of Hexa Sort on hexagons with two initial
  /// stacks.
  static Map<String, Object?> sortHex007() =>
      _read('$_examples/sort-hex-007.level.json');

  /// [sortHex007] as `sort-hex-901`, with a green under seven yellows on
  /// (2,-2) instead of its two initial stacks: the GGGYYY it offers first
  /// makes ten yellows there (HS-04).
  static Map<String, Object?> sortHex901SevenYellows() =>
      sortHex007WithVariant('initialStacks', [
        {
          'cell': [2, -2],
          'stack': ['green', for (var i = 0; i < 7; i++) 'yellow'],
        },
      ])..['id'] = 'sort-hex-901';

  /// [sortHex901SevenYellows] as `sort-hex-902`, with a single goal: the
  /// GGGYYY it offers first wins the level on (1,-1) (HS-05).
  static Map<String, Object?> sortHex902OneGoal() {
    final json = sortHex901SevenYellows()..['id'] = 'sort-hex-902';
    json['variant'] = {..._map(json['variant']), 'goals': 1};
    return json;
  }

  /// [sortHex007] as `sort-hex-903`, on a board of two cells, (0,0) and
  /// (1,0), with a red on (0,0): the GGGYYY it offers first fills the board
  /// on (1,0) and loses the level (HS-05).
  static Map<String, Object?> sortHex903OneEmptyCell() {
    final json = sortHex007WithVariant('initialStacks', [
      {
        'cell': [0, 0],
        'stack': ['red'],
      },
    ])..['id'] = 'sort-hex-903';
    json['variant'] = {
      ..._map(json['variant']),
      'board': [
        [0, 0],
        [1, 0],
      ],
    };
    return json;
  }

  /// [sortAny001] with [key] set to [value] (removed when [value] is
  /// `null`; written as `null` with [explicitNull]).
  static Map<String, Object?> sortAny001With(String key, Object? value) =>
      _with(sortAny001(), key, value);

  /// [sortAny001] declared as a Hexa Fit level for any shape, which the
  /// contract forbids (`allOf` of `level.schema.json`).
  static Map<String, Object?> fitAny() =>
      sortAny001()..addAll({'id': 'fit-any-001', 'gameId': 'hexa-fit'});

  /// [sortAny001] whose variant section has [key] set to [value] (removed
  /// when [value] is `null`; written as `null` with [explicitNull]).
  static Map<String, Object?> sortAny001WithVariant(String key, Object? value) {
    final json = sortAny001();
    json['variant'] = _with(_map(json['variant']), key, value);
    return json;
  }

  /// [sortHex007] whose variant section has [key] set to [value] (removed
  /// when [value] is `null`; written as `null` with [explicitNull]).
  static Map<String, Object?> sortHex007WithVariant(String key, Object? value) {
    final json = sortHex007();
    json['variant'] = _with(_map(json['variant']), key, value);
    return json;
  }

  /// [sortAny001] whose generation has [key] set to [value].
  static Map<String, Object?> sortAny001WithGeneration(String key, int value) {
    final json = sortAny001();
    final variant = _map(json['variant']);
    variant['generation'] = {..._map(variant['generation']), key: value};
    json['variant'] = variant;
    return json;
  }

  /// The value that writes `null` explicitly, instead of removing the key.
  static const explicitNull = _ExplicitNull();

  static Map<String, Object?> _with(
    Map<String, Object?> json,
    String key,
    Object? value,
  ) => switch (value) {
    null => json..remove(key),
    _ExplicitNull() => json..[key] = null,
    _ => json..[key] = value,
  };

  static Map<String, Object?> _map(Object? json) => switch (json) {
    final Map<String, Object?> map => Map.of(map),
    _ => throw StateError('expected a JSON object'),
  };

  static Map<String, Object?> _read(String path) =>
      _map(jsonDecode(File(path).readAsStringSync()));
}

/// Marks a key written as `null` in the JSON (`"board": null`).
final class _ExplicitNull {
  const _ExplicitNull();
}
