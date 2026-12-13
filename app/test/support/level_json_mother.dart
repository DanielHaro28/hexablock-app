import 'dart:convert';
import 'dart:io';

import 'package:hexa_application/hexa_application.dart';

import 'level_mapper_mother.dart';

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

  /// [sortHex007] read as a level, with its names and its variant section,
  /// as a download keeps it (D-202).
  static LevelDefinition sortHex007Level() =>
      LevelMapperMother.ofTheApp().fromJson(sortHex007());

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

  /// A goal on (2,-2) opens the covered comb next to it on (2,-1).
  static Map<String, Object?> sortHex901WithCoveredComb() {
    final json = sortHex901SevenYellows();
    json['variant'] = {
      ..._map(json['variant']),
      'covered': [
        {
          'cell': [2, -1],
          'goals': 1,
        },
      ],
    };
    return json;
  }

  /// [sortHex007] as `sort-hex-008`, with a stack on (3, 0): outside the
  /// radius-2 board of the hexagons, which only the app checks with the
  /// geometry of its cell shape (RN-COM-76).
  static Map<String, Object?> sortHex008WithAStackOutsideTheBoard() =>
      sortHex007WithVariant('initialStacks', [
        {
          'cell': [3, 0],
          'stack': ['red'],
        },
      ])..['id'] = 'sort-hex-008';

  /// [sortHex007] as `sort-hex-016`, the 16th level: one the app does not
  /// ship, after its fifteen levels of Hexa Sort (LVL-01).
  static Map<String, Object?> sortHex016() =>
      sortHex007()..addAll({'id': 'sort-hex-016', 'order': 16});

  /// [sortHex008WithAStackOutsideTheBoard] as `sort-hex-016`, the 16th
  /// level: one the app does not ship, broken (RN-COM-76).
  static Map<String, Object?> sortHex016WithAStackOutsideTheBoard() =>
      sortHex008WithAStackOutsideTheBoard()
        ..addAll({'id': 'sort-hex-016', 'order': 16});

  /// [sortHex007] on a board of two cells with an initial stack on each:
  /// it leaves no empty cell (RN-HS-12).
  static Map<String, Object?> sortHex007WithEveryCellTaken() {
    final json = sortHex007();
    json['variant'] = {
      ..._map(json['variant']),
      'board': [
        [0, 0],
        [1, 0],
      ],
      'initialStacks': [
        {
          'cell': [0, 0],
          'stack': ['red'],
        },
        {
          'cell': [1, 0],
          'stack': ['green'],
        },
      ],
    };
    return json;
  }

  /// [sortHex901SevenYellows] as `sort-hex-902`, with a single goal: the
  /// GGGYYY it offers first wins the level on (1,-1) (HS-05).
  static Map<String, Object?> sortHex902OneGoal() {
    final json = sortHex901SevenYellows()..['id'] = 'sort-hex-902';
    json['variant'] = {..._map(json['variant']), 'goals': 1};
    return json;
  }

  /// [sortHex902OneGoal] as `sort-hex-904`, the last level of the game
  /// (`order` 99): the same move wins it (PRG-01).
  static Map<String, Object?> sortHex904LastOneGoal() =>
      sortHex902OneGoal()..addAll({'id': 'sort-hex-904', 'order': 99});

  /// [sortHex902OneGoal] as `sort-hex-905`, the level just before
  /// [sortHex904LastOneGoal] (`order` 98): the same move wins it (PRG-01).
  static Map<String, Object?> sortHex905BeforeTheLastOneGoal() =>
      sortHex902OneGoal()..addAll({'id': 'sort-hex-905', 'order': 98});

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

  /// `fit-hex-001`: the level of E-HF-NIVEL as the contract writes it.
  static Map<String, Object?> fitHex001() =>
      _read('$_examples/E-HF-NIVEL.fit-hex-001.level.json');

  /// [fitHex001] whose variant section has [key] set to [value] (removed
  /// when [value] is `null`; written as `null` with [explicitNull]).
  static Map<String, Object?> fitHex001WithVariant(String key, Object? value) {
    final json = fitHex001();
    json['variant'] = _with(_map(json['variant']), key, value);
    return json;
  }

  /// [fitHex001] whose first piece has [key] set to [value].
  static Map<String, Object?> fitHex001WithPieceA(String key, Object? value) {
    final json = fitHex001();
    final variant = _map(json['variant']);
    final pieces = [...(variant['pieces']! as List<Object?>)];
    pieces[0] = _with(_map(pieces[0]), key, value);
    json['variant'] = variant..['pieces'] = pieces;
    return json;
  }

  /// `fitHex001` with a third piece, a domino, that is spare (RN-HF-101).
  static Map<String, Object?> fitHex001WithASparePiece() {
    final json = fitHex001();
    final variant = _map(json['variant']);
    (variant['pieces']! as List<Object?>).add(<String, Object?>{
      'id': 'C',
      'color': 'teal',
      'shape': [
        [0, 0],
        [1, 0],
      ],
      'spare': true,
    });
    return json;
  }

  /// [fitHex001] whose reference solution puts A on [cells].
  static Map<String, Object?> fitHex001WithSolutionOfA(List<List<int>> cells) {
    final json = fitHex001();
    final variant = _map(json['variant']);
    variant['solution'] = {..._map(variant['solution']), 'A': cells};
    json['variant'] = variant;
    return json;
  }

  /// [fitHex001] with A as a straight line in the solution and B on the
  /// other cells, so only RN-HF-12 f breaks, which needs the geometry of
  /// the app (E-HF-NIVEL, as `check_contracts.py` writes it).
  static Map<String, Object?> fitHex001WithALine() {
    final json = fitHex001();
    final variant = _map(json['variant']);
    variant['solution'] = {
      'A': [
        [0, 0],
        [1, 0],
        [2, 0],
      ],
      'B': [
        [0, 1],
        [1, 1],
        [2, -1],
      ],
    };
    json['variant'] = variant;
    return json;
  }

  /// Every level of Hexa Fit the app ships, as its file writes it.
  static List<Map<String, Object?>> shippedFit() => [
    for (var number = 1; number <= 18; number++)
      _read(
        'assets/levels/hexa-fit/fit-hex-'
        '${'$number'.padLeft(3, '0')}.json',
      ),
  ];

  /// [sortAny001] with [key] set to [value] (removed when [value] is
  /// `null`; written as `null` with [explicitNull]).
  static Map<String, Object?> sortAny001With(String key, Object? value) =>
      _with(sortAny001(), key, value);

  /// [sortAny001] declared as a Hexa Fit level for any shape, which the
  /// contract forbids (`allOf` of `level.schema.json`).
  static Map<String, Object?> fitAny() =>
      sortAny001()..addAll({'id': 'fit-any-001', 'gameId': 'hexa-fit'});

  /// [sortAny001] declared as `fill-any-001`, a level of a game played by
  /// levels that the app does not have (`LevelMapperMother.fillGameId`).
  static Map<String, Object?> fillAny001() =>
      sortAny001()..addAll({'id': 'fill-any-001', 'gameId': 'hexa-fill'});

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
