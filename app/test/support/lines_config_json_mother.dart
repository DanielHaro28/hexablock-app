import 'dart:convert';
import 'dart:io';

import 'package:hexa_topologies/hexa_topologies.dart';

/// The configuration of Hexa Lines as the app reads it, built in one place
/// (D-176; Khorikov, p. 45): the file the app ships and the broken versions
/// of it that the mapper must refuse (RN-HL-10, RN-HL-23, RNF-11, D-132).
///
/// Each method gives a new map, so a test can change it without touching
/// another one.
abstract final class LinesConfigJsonMother {
  /// The configuration file the app ships, `assets/config/hexa-lines.json`.
  static Map<String, Object?> shipped() =>
      jsonDecode(File('assets/config/hexa-lines.json').readAsStringSync())
          as Map<String, Object?>;

  /// The shipped configuration without its scoring values.
  static Map<String, Object?> withoutScoring() => shipped()..remove('scoring');

  /// The shipped configuration with [pointsPerLineCell] and
  /// [maxStreakMultiplier] as its scoring values.
  static Map<String, Object?> withScoring({
    int pointsPerLineCell = 5,
    int maxStreakMultiplier = 3,
  }) => {
    ...shipped(),
    'scoring': {
      'pointsPerLineCell': pointsPerLineCell,
      'maxStreakMultiplier': maxStreakMultiplier,
    },
  };

  /// A configuration for hexagons whose only family has a weight that is
  /// not a number and no shape.
  static Map<String, Object?> withAMalformedFamily() => {
    'gameId': 'hexa-lines',
    'topologies': {
      'hex': {
        'board': {
          'kind': 'hexagon',
          'size': [4],
        },
        'catalog': [
          {'weight': 'five', 'color': 'red', 'shape': <Object>[]},
        ],
      },
    },
  };

  /// The shipped configuration whose first family has a cell with a value
  /// that is not a number after its two numbers, so only the check of the
  /// whole list, and not the reader of the cell, refuses it.
  static Map<String, Object?> withACellThatIsNotANumber() {
    final json = shipped();
    final hex = (json['topologies']! as Map<String, Object?>)['hex']!;
    final catalog = (hex as Map<String, Object?>)['catalog']! as List<Object?>;
    (catalog.first! as Map<String, Object?>)['shape'] = [
      [0, 1, 'x'],
    ];
    return json;
  }

  /// Reads a cell written as `[q, r]` as a hexagon, as the hex topology of
  /// the app does.
  static HexCoord hexCell(List<int> cell) => switch (cell) {
    [final q, final r] => HexCoord(q, r),
    _ => throw FormatException('expected [q, r]', cell),
  };
}
