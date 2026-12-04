import 'dart:convert';
import 'dart:io';

import 'package:hexablock_app/config/hexa_merge_module.dart';

/// The configuration of Hexa Merge as the app reads it, built in one place
/// (D-176; Khorikov, p. 45): the file the app ships and the broken versions
/// of it that the mapper must refuse (RN-HM-10, RN-HM-21, RN-HM-50, RNF-11,
/// D-132).
///
/// Each broken version changes one thing of the shipped file, and each
/// method gives a new map. The file is read from the folder the tests run
/// in, `app/`.
abstract final class MergeConfigJsonMother {
  /// The configuration file the app ships.
  static Map<String, Object?> shipped() =>
      jsonDecode(File(HexaMergeModule.configAsset).readAsStringSync())
          as Map<String, Object?>;

  /// The shipped configuration with [target] as the target tile.
  static Map<String, Object?> withTarget(Object? target) => {
    ...shipped(),
    'target': target,
  };

  /// The shipped configuration with [percent] as the chance of a 4.
  static Map<String, Object?> withPercentOfFours(Object? percent) => {
    ...shipped(),
    'percentOfFours': percent,
  };

  /// The shipped configuration without any topology.
  static Map<String, Object?> withoutTopologies() =>
      shipped()..remove('topologies');

  /// The shipped configuration whose hexagonal board has a size that is
  /// not a number.
  static Map<String, Object?> withABoardSizeThatIsNotANumber() => {
    ...shipped(),
    'topologies': {
      'hex': {
        'board': {
          'kind': 'hexagon',
          'size': ['two'],
        },
      },
    },
  };

  /// The shipped configuration whose hexagonal entry has no board.
  static Map<String, Object?> withoutABoard() => {
    ...shipped(),
    'topologies': {'hex': <String, Object?>{}},
  };
}
