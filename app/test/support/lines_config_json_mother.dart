import 'dart:convert';
import 'dart:io';

import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/config/hexa_lines_module.dart';

/// The configuration of Hexa Lines as the app reads it, built in one place
/// (D-176; Khorikov, p. 45): the file the app ships and the broken versions
/// of it that the mapper must refuse (RN-HL-10, RN-HL-23, RNF-11, D-132).
///
/// Each broken version changes one thing of the shipped file, so a test
/// shows that the mapper refuses that thing and not another. Each method
/// gives a new map, so a test can change it without touching another one.
/// The file is read from the folder the tests run in, `app/`.
abstract final class LinesConfigJsonMother {
  /// The configuration file the app ships.
  static Map<String, Object?> shipped() =>
      jsonDecode(File(HexaLinesModule.configAsset).readAsStringSync())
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

  /// The shipped configuration whose first family has a weight that is not
  /// a number.
  static Map<String, Object?> withAFamilyWhoseWeightIsNotANumber() =>
      _withTheFirstFamily((family) => family['weight'] = 'five');

  /// The shipped configuration whose first family has no cells.
  static Map<String, Object?> withAFamilyWithoutCells() =>
      _withTheFirstFamily((family) => family['shape'] = <Object?>[]);

  /// The shipped configuration whose first family has a cell with a value
  /// that is not a number after its two numbers, so only the check of the
  /// whole list, and not the reader of the cell, refuses it.
  static Map<String, Object?> withACellThatIsNotANumber() =>
      _withTheFirstFamily(
        (family) => family['shape'] = [
          [0, 1, 'x'],
        ],
      );

  /// Reads a cell written as `[q, r]` as a hexagon. It does what the reader
  /// of the hex topology of the app does (`_hexCoord` in
  /// `config/dependencies.dart`), which is private there.
  static HexCoord hexCell(List<int> cell) => switch (cell) {
    [final q, final r] => HexCoord(q, r),
    _ => throw FormatException('expected [q, r]', cell),
  };

  /// The shipped configuration after [change] on its first family of
  /// hexagons.
  static Map<String, Object?> _withTheFirstFamily(
    void Function(Map<String, Object?> family) change,
  ) {
    final json = shipped();
    switch (json) {
      case {
        'topologies': {
          'hex': {'catalog': [final Map<String, Object?> first, ...]},
        },
      }:
        change(first);
      default:
        throw StateError('The shipped configuration has no hex families');
    }
    return json;
  }
}
