import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/frameworks/ui/game/move_animation.dart';
import 'package:hexablock_app/frameworks/ui/game/move_timeline.dart';

/// The animation of a move as a test sees it (D-176): which events it has
/// reported so far, whether it is playing, and what progress it reached.
final class MoveAnimationDriver {
  /// A driver of the animation on the screen of [_tester].
  MoveAnimationDriver(this._tester);

  final WidgetTester _tester;
  final List<GameEvent<HexCoord>> _shown = [];
  bool _playing = false;
  double _progress = 0;
  Board<HexCoord, int>? _capturedPreviousBoard;
  Board<HexCoord, int>? _drawnBoard;
  bool _disableAnimations = false;

  static const _frame = Duration(milliseconds: 100);

  /// Sets whether `MediaQuery.disableAnimations` is enabled.
  MoveAnimationDriver givenReducedMotion({required bool enabled}) {
    _disableAnimations = enabled;
    return this;
  }

  /// A move with [events] arrives, drawn with one frame of 100 ms for each
  /// of [framed], in order.
  Future<void> whenAMoveArrives(
    List<GameEvent<HexCoord>> events, {
    List<GameEvent<HexCoord>> framed = const [],
  }) {
    final board = Board<HexCoord, int>(const HexTopology(), [
      const HexCoord(0, 0),
    ]);
    return _tester.pumpWidget(
      _wrap(
        MoveAnimation<HexCoord, int>(
          events: events,
          frames: [
            for (final event in framed) BoardFrame(board, _frame, event: event),
          ],
          board: board,
          builder: (context, board, {required playing, overlay, progress = 0}) {
            _playing = playing;
            _progress = progress;
            _drawnBoard = board;
            return const SizedBox();
          },
          onShown: _shown.addAll,
        ),
      ),
    );
  }

  /// A move with [events] arrives on a board with cell `(0, 0)` set to
  /// [cellValue], animated by a continuous timeline of [duration] and [cues].
  Future<void> whenAContinuousMoveArrives(
    List<GameEvent<HexCoord>> events, {
    int? cellValue,
    Duration duration = const Duration(milliseconds: 400),
    List<TimelineCue<HexCoord>> cues = const [],
  }) {
    final base = Board<HexCoord, int>(const HexTopology(), [
      const HexCoord(0, 0),
    ]);
    final board = cellValue == null
        ? base
        : base.withCells({const HexCoord(0, 0): cellValue});
    return _tester.pumpWidget(
      _wrap(
        MoveAnimation<HexCoord, int>(
          events: events,
          board: board,
          overlayOf: (previousBoard, currentBoard, incomingEvents) {
            _capturedPreviousBoard = previousBoard;
            if (duration == Duration.zero) return null;
            return MoveOverlay<HexCoord, int>(
              timeline: _StubTimeline(
                duration: duration,
                cues: cues,
                previousBoard: previousBoard,
                currentBoard: currentBoard,
              ),
              buildPainter: (_, _) => null,
            );
          },
          builder: (context, board, {required playing, overlay, progress = 0}) {
            _playing = playing;
            _progress = progress;
            _drawnBoard = board;
            return const SizedBox();
          },
          onShown: _shown.addAll,
        ),
      ),
    );
  }

  /// The time of one frame goes by.
  Future<void> whenOneFrameGoesBy() => _tester.pump(_frame);

  /// [duration] elapses on the animation clock.
  Future<void> whenTimePasses(Duration duration) => _tester.pump(duration);

  /// The animation ends.
  Future<void> whenTheAnimationEnds() => _tester.pumpAndSettle();

  /// Exactly [events] have been reported, in this order.
  void thenTheEventsShownAre(List<GameEvent<HexCoord>> events) =>
      expect(_shown, events);

  /// Whether the animation is currently blocking interaction (`playing`).
  void thenPlayingIs(bool expected) => expect(_playing, expected);

  /// The last continuous progress reported is close to [expected].
  void thenProgressIsCloseTo(double expected, {double tolerance = 0.05}) =>
      expect(_progress, closeTo(expected, tolerance));

  /// The previous board passed to `timelineOf` had [cellValue] at `(0, 0)`.
  void thenPreviousBoardHad(int? cellValue) =>
      expect(_capturedPreviousBoard?.cell(const HexCoord(0, 0)), cellValue);

  /// The board currently drawn by `builder` has [cellValue] at `(0, 0)`.
  void thenDrawnBoardHas(int? cellValue) =>
      expect(_drawnBoard?.cell(const HexCoord(0, 0)), cellValue);

  Widget _wrap(Widget child) => MediaQuery(
    data: MediaQueryData(disableAnimations: _disableAnimations),
    child: Directionality(textDirection: TextDirection.ltr, child: child),
  );
}

final class _StubTimeline implements MoveTimeline<HexCoord, int> {
  const _StubTimeline({
    required this.duration,
    required this.cues,
    required this.previousBoard,
    required this.currentBoard,
  });

  @override
  final Duration duration;

  @override
  final List<TimelineCue<HexCoord>> cues;

  final Board<HexCoord, int> previousBoard;
  final Board<HexCoord, int> currentBoard;

  @override
  Board<HexCoord, int> boardAt(double t) =>
      t < 0.5 ? previousBoard : currentBoard;

  @override
  Set<HexCoord> hiddenCellsAt(double t) => const {};
}
