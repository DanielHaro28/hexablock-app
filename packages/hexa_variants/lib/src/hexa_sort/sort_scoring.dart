import 'package:hexa_engine/hexa_engine.dart';

import 'sort_state.dart';

/// The values of the Hexa Sort scoring formula that the configuration
/// gives (RNF-11, D-193); the formula itself is the policy (RN-HS-60).
final class SortScoringConfig {
  /// [pointsPerTile] for each transferred tile and [pointsPerGoal] for each
  /// goal met (RN-HS-60; 1 and 100 in D-12).
  ///
  /// Throws an [ArgumentError] if a value is not positive, so a bad
  /// configuration fails where it is read.
  SortScoringConfig({
    required this.pointsPerTile,
    required this.pointsPerGoal,
    this.pointsPerHoneyGoal = defaultPointsPerHoneyGoal,
  }) {
    if (pointsPerTile <= 0) {
      throw ArgumentError.value(
        pointsPerTile,
        'pointsPerTile',
        'must be positive',
      );
    }
    if (pointsPerHoneyGoal <= 0) {
      throw ArgumentError.value(
        pointsPerHoneyGoal,
        'pointsPerHoneyGoal',
        'must be positive',
      );
    }
    if (pointsPerGoal <= 0) {
      throw ArgumentError.value(
        pointsPerGoal,
        'pointsPerGoal',
        'must be positive',
      );
    }
  }

  /// The points of each tile a transfer moves.
  final int pointsPerTile;

  /// The points of each goal met.
  final int pointsPerGoal;

  /// The default honey-cell goal score of RN-HS-103.
  static const defaultPointsPerHoneyGoal = 200;

  /// The points of a goal met on a honey cell (RN-HS-103).
  final int pointsPerHoneyGoal;
}

/// The scoring of Hexa Sort (RN-HS-60): the transferred tiles plus a bonus
/// per goal met.
///
/// The rules call it once per step with that step's events (D-98): placing
/// a stack (`apply`) or drawing the next one (`afterResolve`) scores
/// nothing, so only the cascade of `resolve` adds points. Another formula
/// is another policy, wired in the factory (ARQ-02 §10).
final class SortScoring<C extends Coord>
    implements IScoringPolicy<SortState<C>, SortEvent<C>> {
  /// The scoring with the configured [_values] (RNF-11, D-193).
  const SortScoring(this._values);

  final SortScoringConfig _values;

  @override
  int pointsFor(SortState<C> state, Iterable<SortEvent<C>> events) =>
      events.fold(
        0,
        (sum, event) =>
            sum +
            switch (event) {
              StackTransferred(:final count) => count * _values.pointsPerTile,
              GoalCompleted(:final cell) =>
                state.level.honeyCells.contains(cell)
                    ? _values.pointsPerHoneyGoal
                    : _values.pointsPerGoal,
              SortCountdownChanged() => 0,
              StackPlaced() ||
              StackOffered() ||
              StackRemoved() ||
              StacksSwapped() ||
              StackDiscarded() => 0,
            },
      );
}
