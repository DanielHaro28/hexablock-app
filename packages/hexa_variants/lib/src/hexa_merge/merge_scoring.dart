import 'package:hexa_engine/hexa_engine.dart';

import 'merge_state.dart';

/// The scoring of Hexa Merge (RN-HM-60, 61, D-98): each fusion adds the
/// points of the tile it produced, its value (2 + 2 → 4 points). Sliding
/// without fusing and a new tile score nothing.
///
/// The rules call it with the events of the step that slid and fused. A
/// different policy (for example, a bonus for several fusions in one
/// slide) is a new class or a decorator wired in the factory, not a change
/// to the rules (ARQ-02 §10).
final class MergeScoring<C extends Coord>
    implements IScoringPolicy<MergeState<C>, MergeEvent<C>> {
  /// The scoring of RN-HM-60.
  const MergeScoring();

  @override
  int pointsFor(MergeState<C> state, Iterable<MergeEvent<C>> events) =>
      events.fold(
        0,
        (sum, event) =>
            sum +
            switch (event) {
              TilesMerged(:final tile) => tile.mergePoints,
              TilesSlid() || TileSpawned() => 0,
            },
      );
}
