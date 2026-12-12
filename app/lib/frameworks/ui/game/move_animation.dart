import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../../theme/app_motion.dart';
import '../board/board_geometry.dart';
import 'move_timeline.dart';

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

/// Pairs a pure [MoveTimeline] with its overlay painter builder, keeping the
/// concrete timeline subtype captured in [buildPainter] without runtime casts.
final class MoveOverlay<C extends Coord, TCell extends Object> {
  /// Pairs [timeline] with [buildPainter].
  const MoveOverlay({
    required this.timeline,
    required this.buildPainter,
    this.decorateBoard,
    this.hasReducedMotionTiming = false,
  });

  /// Whether the timeline already uses reduced-motion timing.
  final bool hasReducedMotionTiming;

  /// Optional widget decoration synchronized with the timeline.
  final Widget Function(
    BuildContext context,
    BoardGeometry<C> geometry,
    Widget board,
    double progress,
  )?
  decorateBoard;

  /// Pure temporal timeline of the move.
  final MoveTimeline<C, TCell> timeline;

  /// Builds the overlay painter for [geometry] at normalized [progress].
  final CustomPainter? Function(BoardGeometry<C> geometry, double progress)
  buildPainter;
}

/// Builds a [MoveOverlay] for the move that turned [previousBoard] (and
/// [previousState]) into [state] with [events], or `null` when nothing animates
/// continuously.
typedef MoveOverlayBuilder<C extends Coord, TCell extends Object, TState> =
    MoveOverlay<C, TCell>? Function(
      Board<C, TCell> previousBoard,
      TState? previousState,
      TState state,
      List<GameEvent<C>> events,
    );

/// Builds a [MoveOverlay] given [previousBoard], [board] and [events], or
/// `null` when no continuous animation applies.
typedef MoveOverlayFactory<C extends Coord, TCell extends Object> =
    MoveOverlay<C, TCell>? Function(
      Board<C, TCell> previousBoard,
      Board<C, TCell> board,
      List<GameEvent<C>> events,
    );

/// Builds what draws the board of a game: the [board] to draw now, whether
/// the animation of a move is still [playing], and for continuous timelines
/// the active [overlay] and its normalized [progress] (`0.0` to `1.0`).
typedef AnimatedBoardBuilder<C extends Coord, TCell extends Object> =
    Widget Function(
      BuildContext context,
      Board<C, TCell> board, {
      required bool playing,
      MoveOverlay<C, TCell>? overlay,
      double progress,
    });

/// Plays either a continuous [MoveTimeline] (from [overlayOf]) or discrete
/// [frames] of each new move, and then draws the final [board] of the game
/// (D-190, ARQ-02 §6).
///
/// A move is new when its [events] are a new list. Non-move updates (a
/// preview, a saved record) keep the same [events] list and do not cut the
/// animation short, unless the [board] changed too (a new game), which ends
/// it. While animating, [builder] gets `playing: true`, so the screen ignores
/// taps on the cells until the animation ends.
///
/// [onShown] gets each event of a move once, when the board shows it (D-166):
/// at each frame or [TimelineCue], or when the animation ends if no cue
/// covers it. Respects `MediaQuery.disableAnimations` by shortening continuous
/// timelines to [AppMotion.reducedFade].
final class MoveAnimation<C extends Coord, TCell extends Object>
    extends StatefulWidget {
  /// The animation of the move of [events], drawn by [builder].
  const MoveAnimation({
    required this.events,
    required this.board,
    required this.builder,
    this.frames = const [],
    this.overlayOf,
    this.onShown,
    super.key,
  });

  /// The events of the last move.
  final List<GameEvent<C>> events;

  /// The discrete frames that animate them, in order.
  final List<BoardFrame<C, TCell>> frames;

  /// Optional continuous overlay factory for the move.
  final MoveOverlayFactory<C, TCell>? overlayOf;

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
  late final AnimationController _clock =
      AnimationController(
          vsync: this,
          animationBehavior: AnimationBehavior.preserve,
        )
        ..addListener(_onTick)
        ..addStatusListener(_endWhenCompleted);

  List<BoardFrame<C, TCell>> _frames = const [];
  MoveOverlay<C, TCell>? _overlay;
  List<TimelineCue<C>> _cues = const [];

  /// How long the active animation lasts.
  Duration _length = Duration.zero;

  /// The index of the discrete frame shown now, or `null` when idle or playing
  /// a continuous timeline.
  int? _shown;

  /// The events of the move that the board has not shown yet.
  final List<GameEvent<C>> _pending = [];

  /// How many frames or cues of the move have reported their event.
  int _reported = 0;

  bool get _playing => _overlay != null || _shown != null;

  @override
  void initState() {
    super.initState();
    // Events already there when this is built belong to a move that was
    // shown before: it is drawn again, but not reported again.
    _playFrames(widget.frames, const []);
  }

  @override
  void didUpdateWidget(MoveAnimation<C, TCell> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.events, widget.events)) {
      if (oldWidget.board != widget.board) {
        _playFrames(const [], const [], flushPending: false);
      }
      return;
    }
    final overlay = widget.overlayOf?.call(
      oldWidget.board,
      widget.board,
      widget.events,
    );
    if (overlay != null && overlay.timeline.duration > Duration.zero) {
      _playOverlay(overlay, widget.events);
    } else if (widget.frames.isNotEmpty || oldWidget.board != widget.board) {
      _playFrames(
        widget.frames,
        widget.events,
        flushPending: widget.events.isNotEmpty,
      );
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

  void _flushPending() {
    if (_pending.isEmpty) return;
    final rest = List.of(_pending);
    _pending.clear();
    _report(rest);
  }

  void _playOverlay(MoveOverlay<C, TCell> overlay, List<GameEvent<C>> events) {
    _flushPending();
    _reported = 0;
    _frames = const [];
    _shown = null;
    _overlay = overlay;
    _cues = List.of(overlay.timeline.cues)
      ..sort((a, b) => a.at.compareTo(b.at));
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final rawDuration = overlay.timeline.duration;
    _length =
        reduced &&
            !overlay.hasReducedMotionTiming &&
            rawDuration > AppMotion.reducedFade
        ? AppMotion.reducedFade
        : rawDuration;
    _pending.addAll(events);
    _reportCuesUpTo(0);
    _clock
      ..duration = _length
      ..forward(from: 0);
  }

  void _playFrames(
    List<BoardFrame<C, TCell>> frames,
    List<GameEvent<C>> events, {
    bool flushPending = true,
  }) {
    if (flushPending) {
      _flushPending();
    } else {
      _pending.clear();
    }
    _reported = 0;
    _overlay = null;
    _cues = const [];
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

  void _onTick() {
    if (_overlay != null) {
      _reportCuesUpTo(_clock.value);
      setState(() {});
      return;
    }
    _showFrameOfNow();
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
    setState(() {
      _shown = null;
      _overlay = null;
      _cues = const [];
    });
    _flushPending();
  }

  void _reportCuesUpTo(double progress) {
    final ready = <GameEvent<C>>[];
    while (_reported < _cues.length && _cues[_reported].at <= progress + 1e-6) {
      final event = _cues[_reported].event;
      _reported++;
      if (_pending.remove(event)) ready.add(event);
    }
    _report(ready);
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
  Widget build(BuildContext context) {
    if (_overlay case final overlay?) {
      final progress = _clock.value;
      return widget.builder(
        context,
        overlay.timeline.boardAt(progress),
        playing: true,
        overlay: overlay,
        progress: progress,
      );
    }
    return widget.builder(context, switch (_shown) {
      null => widget.board,
      final shown => _frames[shown].board,
    }, playing: _playing);
  }
}
