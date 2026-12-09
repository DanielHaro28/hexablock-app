import 'package:hexa_engine/hexa_engine.dart';

/// A milestone along a continuous [MoveTimeline] where [event] becomes visible
/// on the board so synchronized audio can play (D-166).
final class TimelineCue<C extends Coord> {
  /// Reports [event] when normalized progress reaches [at] (`0.0` to `1.0`).
  const TimelineCue({required this.at, required this.event});

  /// Normalized progress in `[0.0, 1.0]` when [event] starts.
  final double at;

  /// The game event shown at [at].
  final GameEvent<C> event;
}

/// Pure temporal description of a move animation over normalized progress
/// `t ∈ [0.0, 1.0]`, with no `Canvas` or widget dependencies (SRP / DIP).
///
/// Variants implement this interface to describe what the base board shows
/// ([boardAt]), which cells are temporarily hidden from the base layer
/// ([hiddenCellsAt]), and when each event should be announced ([cues]).
abstract interface class MoveTimeline<C extends Coord, TCell extends Object> {
  /// Total duration of the animation (`Duration.zero` means nothing to play).
  Duration get duration;

  /// Milestones announcing events as progress advances (D-166).
  List<TimelineCue<C>> get cues;

  /// The base board drawn beneath the animated overlay at progress [t].
  Board<C, TCell> boardAt(double t);

  /// Cells hidden on the base board at progress [t] while drawn by the overlay.
  Set<C> hiddenCellsAt(double t);
}

/// Builds a continuous [MoveTimeline] for the move that turned [previousBoard]
/// into [state] with [events], or `null` when the move draws immediately.
typedef TimelineBuilder<C extends Coord, TCell extends Object, TState> =
    MoveTimeline<C, TCell>? Function(
      Board<C, TCell> previousBoard,
      TState state,
      List<GameEvent<C>> events,
    );
