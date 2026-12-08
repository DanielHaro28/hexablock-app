import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/frameworks/ui/game/move_animation.dart';

/// The animation of a move as a test sees it (D-176): which events it has
/// reported so far.
final class MoveAnimationDriver {
  /// A driver of the animation on the screen of [_tester].
  MoveAnimationDriver(this._tester);

  final WidgetTester _tester;
  final List<GameEvent<HexCoord>> _shown = [];

  static const _frame = Duration(milliseconds: 100);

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
      Directionality(
        textDirection: TextDirection.ltr,
        child: MoveAnimation<HexCoord, int>(
          events: events,
          frames: [
            for (final event in framed) BoardFrame(board, _frame, event: event),
          ],
          board: board,
          builder: (context, board, {required playing}) => const SizedBox(),
          onShown: _shown.addAll,
        ),
      ),
    );
  }

  /// The time of one frame goes by.
  Future<void> whenOneFrameGoesBy() => _tester.pump(_frame);

  /// The animation ends.
  Future<void> whenTheAnimationEnds() => _tester.pumpAndSettle();

  /// Exactly [events] have been reported, in this order.
  void thenTheEventsShownAre(List<GameEvent<HexCoord>> events) =>
      expect(_shown, events);
}
