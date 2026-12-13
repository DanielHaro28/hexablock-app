import '../board/board_surface.dart';

/// A milestone along a continuous [MoveTimeline] where [event] becomes visible
/// on the board so synchronized audio can play (D-166).
final class TimelineCue<TEvent> {
  /// Reports [event] when normalized progress reaches [at] (`0.0` to `1.0`).
  const TimelineCue({required this.at, required this.event});

  /// Normalized progress in `[0.0, 1.0]` when [event] starts.
  final double at;

  /// The game event shown at [at].
  final TEvent event;
}

/// Pure temporal description of a move animation over normalized progress
/// `t ∈ [0.0, 1.0]`, with no `Canvas` or widget dependencies (SRP / DIP).
///
/// Variants implement this interface to describe what the base board shows
/// ([boardAt]), which cells are temporarily hidden from the base layer
/// ([hiddenCellsAt]), and when each event should be announced ([cues]).
abstract interface class MoveTimeline<
  C extends Object,
  TCell extends Object,
  TEvent
> {
  /// Total duration of the animation (`Duration.zero` means nothing to play).
  Duration get duration;

  /// Milestones announcing events as progress advances (D-166), ordered by
  /// ascending [TimelineCue.at].
  List<TimelineCue<TEvent>> get cues;

  /// The base board drawn beneath the animated overlay at progress [t].
  BoardSurface<C, TCell> boardAt(double t);

  /// Cells hidden on the base board at progress [t] while drawn by the overlay.
  Set<C> hiddenCellsAt(double t);
}
