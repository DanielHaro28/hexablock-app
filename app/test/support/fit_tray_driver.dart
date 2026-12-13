import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/frameworks/ui/board/board_drag_context.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_tray.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';

/// The tray of Hexa Fit on its own, as the player touches it (D-176).
final class FitTrayDriver {
  /// A driver of the tray of [_tester].
  FitTrayDriver(this._tester);

  final WidgetTester _tester;

  final _selected = <PieceId>[];
  final _targeted = <PieceId>[];
  bool _waits = false;
  bool _open = false;

  /// A marked power waits for a piece.
  void givenAPowerWaitsForAPiece() => _waits = true;

  /// The player taps [piece].
  Future<void> whenThePlayerTaps(PieceId piece) async {
    await _openTheTray();
    await _tester.tap(find.byKey(FitKeys.piece(piece.value)));
    await _tester.pumpAndSettle();
  }

  /// The player drags [piece] out of the tray and lets it go.
  Future<void> whenThePlayerDrags(PieceId piece) async {
    await _openTheTray();
    await _tester.drag(
      find.byKey(FitKeys.piece(piece.value)),
      const Offset(0, -200),
    );
    await _tester.pumpAndSettle();
  }

  /// The power took [pieces].
  void thenThePowerTook(List<PieceId> pieces) => expect(_targeted, pieces);

  /// [pieces] became the selected one.
  void thenTheSelectedWas(List<PieceId> pieces) => expect(_selected, pieces);

  Future<void> _openTheTray() async {
    if (_open) return;
    _open = true;
    const layout = HexLayout();
    final state = FitStateMother.start();
    await _tester.pumpWidget(
      HexaBlockApp(
        home: Center(
          child: FitTray<HexCoord>(
            state: state,
            layout: layout,
            drag: BoardDragContext(
              layout,
              anchorOf: (cells) =>
                  state.board.topology.inReadingOrder(cells).first,
            ),
            onDragEnd: () {},
            selected: null,
            onSelect: _selected.add,
            onTarget: _waits ? _targeted.add : null,
          ),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }
}
