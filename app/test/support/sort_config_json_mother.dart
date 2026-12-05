import 'dart:convert';
import 'dart:io';

import 'package:hexablock_app/config/hexa_sort_module.dart';

/// The configuration of Hexa Sort, `assets/config/hexa-sort.json`, as
/// JSON (D-176): the file the app ships and broken versions of it.
///
/// Each broken version changes one thing of the shipped file, so a test
/// shows that the mapper refuses that thing and not another. Each method
/// gives a new map. The file is read from the folder the tests run in,
/// `app/`.
abstract final class SortConfigJsonMother {
  /// The configuration file the app ships.
  static Map<String, Object?> shipped() =>
      jsonDecode(File(HexaSortModule.configAsset).readAsStringSync())
          as Map<String, Object?>;

  /// The shipped configuration without its scoring values.
  static Map<String, Object?> withoutScoring() => shipped()..remove('scoring');

  /// [shipped] without a board for any cell shape: a mistake of the app.
  static Map<String, Object?> withoutBoards() =>
      shipped()..['topologies'] = const <String, Object?>{};

  /// The shipped configuration with [pointsPerTile] and [pointsPerGoal] as
  /// its scoring values.
  static Map<String, Object?> withScoring({
    int pointsPerTile = 1,
    int pointsPerGoal = 100,
  }) => {
    ...shipped(),
    'scoring': {'pointsPerTile': pointsPerTile, 'pointsPerGoal': pointsPerGoal},
  };

  /// The shipped configuration whose points per goal are not a number.
  static Map<String, Object?> withPointsPerGoalThatAreNotANumber() => {
    ...shipped(),
    'scoring': {'pointsPerTile': 1, 'pointsPerGoal': 'hundred'},
  };
}
