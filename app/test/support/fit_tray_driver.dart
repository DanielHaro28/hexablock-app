import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/presentation/game/coord_key_codec.dart';
import 'package:hexablock_app/adapters/presentation/hexa_fit/fit_projection_mapper.dart';
import 'package:hexablock_app/frameworks/ui/board/board_drag_context.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_tray.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';
import 'package:hexablock_app/frameworks/ui/topologies/keyed_topology_layout.dart';

/// The tray of Hexa Fit on its own, as the player touches it (D-176).
final class FitTrayDriver {
  /// A driver of the tray of [_tester].
  FitTrayDriver(this._tester);

  static final _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );
  static final _layout = KeyedTopologyLayout<HexCoord>(
    const HexLayout(),
    _codec,
  );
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
    final layout = _layout;
    final state = FitStateMother.start();
    await _tester.pumpWidget(
      HexaBlockApp(
        home: Center(
          child: FitTray(
            extra: FitProjectionMapper(_codec).extraOf(state),
            layout: layout,
            drag: BoardDragContext(layout, anchorOf: (cells) => cells.first),
            onDragEnd: () {},
            selected: null,
            onSelect: (id) => _selected.add(PieceId(id)),
            onTarget: _waits ? (id) => _targeted.add(PieceId(id)) : null,
          ),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }
}
