import 'fit_level.dart';

/// The stars of a completed level of Hexa Fit (RN-HF-62): one for completing
/// it, one for the moves and one for the active time. They are independent,
/// so the player can be told which one is missing (RN-HF-64).
final class FitStars {
  /// The stars of a level completed with [moves] moves in [time] of active
  /// time, with the [thresholds] of the level. Reaching a threshold exactly
  /// still earns its star. A `null` [time] was not measured, so it does not
  /// earn the time star.
  FitStars.of(
    StarThresholds thresholds, {
    required int moves,
    required Duration? time,
  }) : forMoves = moves <= thresholds.moves,
       forTime = time != null && time <= thresholds.time;

  /// Whether the star of the moves was earned.
  final bool forMoves;

  /// Whether the star of the time was earned.
  final bool forTime;

  /// Whether each star was earned: completing, moves and time, in the order
  /// the screen shows them.
  List<bool> get earned => [true, forMoves, forTime];

  /// How many stars were earned, from 1 to 3 (RN-HF-60).
  int get count => earned.where((star) => star).length;

  @override
  String toString() => 'FitStars(moves: $forMoves, time: $forTime)';
}
