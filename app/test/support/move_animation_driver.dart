import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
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
  BoardSurface<HexCoord, int>? _capturedPreviousBoard;
  BoardSurface<HexCoord, int>? _drawnBoard;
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
    final board = BoardSurface<HexCoord, int>.fromEntries(
      const [HexCoord(0, 0)],
      (_) => null,
    );
    return _tester.pumpWidget(
      _wrap(
        MoveAnimation<HexCoord, int, GameEvent<HexCoord>>(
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

  /// Plays a continuous move with [events] and [eventBatchId] to completion.
  Future<void> givenAContinuousMoveFinished(
    List<GameEvent<HexCoord>> events, {
    int? cellValue,
    required int eventBatchId,
    Duration duration = const Duration(milliseconds: 200),
  }) async {
    await whenAContinuousMoveArrives(
      const [],
      cellValue: 1,
      eventBatchId: eventBatchId - 1,
    );
    await whenAContinuousMoveArrives(
      events,
      cellValue: cellValue,
      eventBatchId: eventBatchId,
      duration: duration,
    );
    await whenTheAnimationEnds();
  }

  /// A move with [events] arrives on a board with cell `(0, 0)` set to
  /// [cellValue], animated by a continuous timeline of [duration] and [cues].
  Future<void> whenAContinuousMoveArrives(
    List<GameEvent<HexCoord>> events, {
    int? cellValue,
    int? eventBatchId,
    Duration duration = const Duration(milliseconds: 400),
    List<TimelineCue<GameEvent<HexCoord>>> cues = const [],
  }) {
    final board = BoardSurface<HexCoord, int>.fromEntries(
      const [HexCoord(0, 0)],
      (_) => cellValue,
    );
    return _tester.pumpWidget(
      _wrap(
        MoveAnimation<HexCoord, int, GameEvent<HexCoord>>(
          events: events,
          eventBatchId: eventBatchId,
          board: board,
          overlayOf: (previousBoard, currentBoard, incomingEvents) {
            _capturedPreviousBoard = previousBoard;
            if (duration == Duration.zero) return null;
            return MoveOverlay<HexCoord, int, GameEvent<HexCoord>>(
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

  /// The previous board passed to `overlayOf` had [cellValue] at `(0, 0)`.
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

final class _StubTimeline
    implements MoveTimeline<HexCoord, int, GameEvent<HexCoord>> {
  const _StubTimeline({
    required this.duration,
    required this.cues,
    required this.previousBoard,
    required this.currentBoard,
  });

  @override
  final Duration duration;

  @override
  final List<TimelineCue<GameEvent<HexCoord>>> cues;

  final BoardSurface<HexCoord, int> previousBoard;
  final BoardSurface<HexCoord, int> currentBoard;

  @override
  BoardSurface<HexCoord, int> boardAt(double t) =>
      t < 0.5 ? previousBoard : currentBoard;

  @override
  Set<HexCoord> hiddenCellsAt(double t) => const {};
}
