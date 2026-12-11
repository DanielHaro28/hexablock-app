import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

/// Reads the configuration of Hexa Merge for one topology from
/// `assets/config/hexa-merge.json` (D-132, RN-COM-04, RNF-11).
///
/// The file has the chance of a new 4 (RN-HM-21, D-13) and the target tile
/// (RN-HM-50), shared by every topology, and one entry per topology id with
/// its board shape (RN-HM-10). A file that does not have this shape fails
/// with a [FormatException], and a value out of range with the
/// [ArgumentError] of the domain when the factory is built, so a bad
/// configuration fails when the game opens and not in the middle of it.
final class MergeConfigMapper {
  /// The mapper.
  const MergeConfigMapper();

  /// The configuration for [topologyId] in [json].
  MergeConfig fromJson(Map<String, Object?> json, String topologyId) {
    final entry = switch (json['topologies']) {
      final Map<String, Object?> topologies => switch (topologies[topologyId]) {
        final Map<String, Object?> entry => entry,
        _ => throw FormatException('no Hexa Merge entry for $topologyId'),
      },
      _ => throw const FormatException('no topologies in the configuration'),
    };
    final board = switch (entry) {
      {
        'board': {'kind': final String kind, 'size': final List<Object?> size},
      } =>
        ShapeSpec(kind, _ints(size)),
      _ => throw FormatException('malformed entry for $topologyId', entry),
    };
    return switch (json) {
      {'percentOfFours': final int percentOfFours} => MergeConfig(
        board: board,
        percentOfFours: percentOfFours,
        target: targetOf(json),
      ),
      _ => throw const FormatException('no percentOfFours'),
    };
  }

  /// The target tile in [json], the same on every topology (RN-HM-50).
  int targetOf(Map<String, Object?> json) => switch (json['target']) {
    final int target => target,
    _ => throw const FormatException('no target'),
  };

  List<int> _ints(List<Object?> json) {
    final ints = json.whereType<int>().toList();
    if (ints.length != json.length) {
      throw FormatException('expected a list of integers', json);
    }
    return ints;
  }
}
