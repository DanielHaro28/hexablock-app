import 'package:hexa_engine/hexa_engine.dart';

/// Reads the default board of a variant on a cell shape from its
/// configuration file (`assets/config/<gameId>.json`): the `board` of the
/// entry of that topology, as in RN-TOP-11 and RN-TOP-12.
///
/// A variant whose levels bring their own board (Hexa Sort, RN-HS-10) uses
/// it for the levels of topology `any`. Any variant with a fixed board per
/// cell shape can read it here; only the shape is checked, since the
/// topology checks the kind and the size when it builds the board. Its
/// errors name no value, as the level mappers' (SEC-MOB-06).
final class BoardConfigMapper {
  /// The mapper.
  const BoardConfigMapper();

  /// The board of [topologyId] in [json].
  ///
  /// Throws a [FormatException] if the configuration has no entry for
  /// [topologyId] or its board is malformed.
  ShapeSpec boardOf(
    Map<String, Object?> json,
    String topologyId,
  ) => switch (json['topologies']) {
    final Map<String, Object?> topologies => switch (topologies[topologyId]) {
      {
        'board': {'kind': final String kind, 'size': final List<Object?> size},
      } =>
        ShapeSpec(kind, _ints(size)),
      null => throw const FormatException('no entry for the topology'),
      _ => throw const FormatException('malformed board'),
    },
    _ => throw const FormatException('no topologies in the configuration'),
  };

  static List<int> _ints(List<Object?> json) {
    final ints = json.whereType<int>().toList();
    if (ints.length != json.length) {
      throw const FormatException('expected a list of integers');
    }
    return ints;
  }
}
