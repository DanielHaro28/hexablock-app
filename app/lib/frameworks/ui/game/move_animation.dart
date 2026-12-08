import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// One frame of the animation of a move: the [board] the screen draws and
/// for how long ([duration]).
final class BoardFrame<C extends Coord, TCell extends Object> {
  /// A frame that draws [board] for [duration], and starts showing [event].
  const BoardFrame(this.board, this.duration, {this.event});

  /// What the board shows in this frame.
  final Board<C, TCell> board;

  /// How long the frame stays.
  final Duration duration;

  /// The event that this frame starts to show, or `null` if it goes on with
  /// the one of the frame before.
  final GameEvent<C>? event;
}

/// Turns the events of the last move of a game in [TState] into the frames
/// that animate it, in order (RN-COM-25, D-32), or none to draw the state
/// straight away.
typedef FramesBuilder<C extends Coord, TCell extends Object, TState> =
    List<BoardFrame<C, TCell>> Function(
      TState state,
      List<GameEvent<C>> events,
    );

/// Builds what draws the board of a game: the board to draw now and
/// whether the animation of a move is still playing.
typedef AnimatedBoardBuilder<C extends Coord, TCell extends Object> =
    Widget Function(
      BuildContext context,
      Board<C, TCell> board, {
      required bool playing,
    });

/// Plays the [frames] of each new move, one after the other, and then
/// draws the [board] of the game (D-190, ARQ-02 §6).
///
/// A move is new when its [events] are a new list with [frames] to play.
/// The game screen state also changes with no move (a preview, a saved
/// record), with no events: that does not cut the animation short, unless
/// the [board] changed too (a new game), which ends it. While the frames
/// play, [builder] gets `playing: true`, so the screen ignores the taps on
/// the cells until the animation ends.
///
/// [onShown] gets each event of a move once, when the board shows it (D-166):
/// with the frame that starts it, or when the animation ends if no frame
/// does. A move with no frames gives all its events at once. The events it is
/// first built with are not new, so it does not report them.
final class MoveAnimation<C extends Coord, TCell extends Object>
    extends StatefulWidget {
  /// The animation of the move of [events], drawn by [builder].
  const MoveAnimation({
    required this.events,
    required this.frames,
    required this.board,
    required this.builder,
    this.onShown,
    super.key,
  });

  /// The events of the last move.
  final List<GameEvent<C>> events;

  /// The frames that animate them, in order.
  final List<BoardFrame<C, TCell>> frames;

  /// The board once the move is over.
  final Board<C, TCell> board;

  /// Builds what draws the board.
  final AnimatedBoardBuilder<C, TCell> builder;

  /// Told the events of a move as the board shows them.
  final ValueChanged<List<GameEvent<C>>>? onShown;

  @override
  State<MoveAnimation<C, TCell>> createState() =>
      _MoveAnimationState<C, TCell>();
}

final class _MoveAnimationState<C extends Coord, TCell extends Object>
    extends State<MoveAnimation<C, TCell>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this)
    ..addListener(_showFrameOfNow)
    ..addStatusListener(_endWhenCompleted);

  List<BoardFrame<C, TCell>> _frames = const [];

  /// How long all the frames of the move last.
  Duration _length = Duration.zero;

  /// The index of the frame shown now, or `null` once the move is over.
  int? _shown;

  /// The events of the move that the board has not shown yet.
  final List<GameEvent<C>> _pending = [];

  /// How many frames of the move have reported their event.
  int _reported = 0;

  @override
  void initState() {
    super.initState();
    // Events already there when this is built belong to a move that was
    // shown before: it is drawn again, but not reported again.
    _play(widget.frames, const []);
  }

  @override
  void didUpdateWidget(MoveAnimation<C, TCell> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.events, widget.events)) return;
    if (widget.frames.isNotEmpty || oldWidget.board != widget.board) {
      _play(widget.frames, widget.events);
    } else {
      // Nothing new to draw, such as a rejected move.
      _report(widget.events);
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _play(List<BoardFrame<C, TCell>> frames, List<GameEvent<C>> events) {
    _pending.clear();
    _reported = 0;
    _length = frames.fold(Duration.zero, (sum, frame) => sum + frame.duration);
    _frames = frames;
    if (_length == Duration.zero) {
      _clock.stop();
      _shown = null;
      _report(events);
      return;
    }
    _pending.addAll(events);
    _shown = 0;
    _reportFrames(0);
    _clock
      ..duration = _length
      ..forward(from: 0);
  }

  void _showFrameOfNow() {
    final now = _length * _clock.value;
    var end = Duration.zero;
    for (var index = 0; index < _frames.length; index++) {
      end += _frames[index].duration;
      if (now < end) {
        if (index != _shown) {
          setState(() => _shown = index);
          _reportFrames(index);
        }
        return;
      }
    }
  }

  void _endWhenCompleted(AnimationStatus status) {
    if (!status.isCompleted) return;
    setState(() => _shown = null);
    final rest = List.of(_pending);
    _pending.clear();
    _report(rest);
  }

  /// Reports the events started by the frames up to [index], also by the ones
  /// a slow device skipped.
  void _reportFrames(int index) {
    final reached = _frames.take(index + 1).skip(_reported);
    _reported = index + 1;
    _report([
      for (final frame in reached)
        if (frame.event case final event? when _pending.remove(event)) event,
    ]);
  }

  void _report(List<GameEvent<C>> events) {
    if (events.isNotEmpty) widget.onShown?.call(events);
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, switch (_shown) {
        null => widget.board,
        final shown => _frames[shown].board,
      }, playing: _shown != null);
}
