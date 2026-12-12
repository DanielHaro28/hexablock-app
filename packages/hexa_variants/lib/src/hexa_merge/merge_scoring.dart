import 'package:hexa_engine/hexa_engine.dart';

import 'merge_state.dart';

/// The scoring of Hexa Merge (RN-HM-60, 61, D-98): each fusion adds the
/// points of the tile it produced, its value (2 + 2 → 4 points), times
/// the [flowerMultiplier] when it lands on the flower (RN-HM-103). Sliding
/// without fusing, a new tile, the modifiers and the powers score nothing
/// (RN-HM-90).
///
/// The rules call it with the events of the step that slid and fused. A
/// different policy (for example, a bonus for several fusions in one
/// slide) is a new class or a decorator wired in the factory, not a change
/// to the rules (ARQ-02 §10).
final class MergeScoring<C extends Coord>
    implements IScoringPolicy<MergeState<C>, MergeEvent<C>> {
  /// The scoring of RN-HM-60, where a merge on the flower scores
  /// [flowerMultiplier] times (1 in a game without modifiers).
  const MergeScoring({this.flowerMultiplier = 1});

  /// How many times its points a merge on the flower scores (RN-HM-103).
  final int flowerMultiplier;

  /// The points of [events], with [state] still holding the flower they
  /// may land on.
  @override
  int pointsFor(MergeState<C> state, Iterable<MergeEvent<C>> events) =>
      events.fold(
        0,
        (sum, event) =>
            sum +
            switch (event) {
              TilesMerged(:final cell, :final tile) =>
                cell == state.flower
                    ? tile.mergePoints * flowerMultiplier
                    : tile.mergePoints,
              TilesSlid() ||
              TileSpawned() ||
              StonePlaced() ||
              TileFellAsleep() ||
              TileWokeUp() ||
              FlowerPlaced() ||
              FlowerUsed() ||
              CellHammered() ||
              TilesSwapped() ||
              TilesSwept() => 0,
            },
      );
}
