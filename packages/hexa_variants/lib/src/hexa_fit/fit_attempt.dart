import 'package:hexa_engine/hexa_engine.dart';

import 'fit_stars.dart';
import 'fit_state.dart';

/// One attempt at a level of Hexa Fit: its moves, the time the player is
/// credited with and the stars they earn (RN-HF-62).
///
/// The victory sheet and the progress both read it, so the attempt the
/// player sees is the one that is kept, also with the Hourglass (RN-HF-92).
final class FitAttempt {
  /// The attempt of [state] after [activeTime] of active time, with what the
  /// Hourglass stopped taken off (RN-HF-92).
  ///
  /// A `null` [activeTime] means the time was not measured: the attempt has
  /// no [time] and does not earn the time star, so a missing clock never
  /// counts as a zero.
  FitAttempt.of(FitState<Coord> state, {required Duration? activeTime})
    : this._(state, activeTime == null ? null : state.playedTime(activeTime));

  FitAttempt._(FitState<Coord> state, this.time)
    : moves = state.moves,
      stars = FitStars.of(
        state.level.thresholds,
        moves: state.moves,
        time: time,
      );

  /// The moves that count for the stars (RN-HF-61).
  final int moves;

  /// The time the player is credited with, or `null` if it was not measured.
  final Duration? time;

  /// The stars of the attempt.
  final FitStars stars;

  @override
  String toString() => 'FitAttempt(moves: $moves, time: $time, $stars)';
}
