import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/board/cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/board/hex_layout.dart';

/// The board of any game as the player touches it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1; #174, H6): the generic `BoardView`, with no variant.
///
/// A test only says what happens: `when…` taps a cell or a point off the
/// board, and `then…` checks which cells the board reported. The driver is
/// the only place that knows where a cell is drawn on the screen (Martin,
/// cap. 28, p. 252). The board is the hexagon of radius 4 in a fixed
/// rectangle, shown on the first `when…`.
final class BoardViewDriver {
  /// A driver of the board on the screen of [_tester].
  BoardViewDriver(this._tester);

  final WidgetTester _tester;

  static const _key = ValueKey<String>('board-under-test');
  static const _layout = HexLayout();
  static const _size = Size(360, 400);

  final _board = Board<HexCoord, String>.of(
    const HexTopology(),
    ShapeSpec(HexTopology.hexagon, const [4]),
  );
  final _reported = <HexCoord>[];
  bool _shown = false;

  /// The player taps the center of [cell].
  Future<void> whenThePlayerTaps(HexCoord cell) async {
    await _show();
    final geometry = BoardGeometry.fit(_layout, _board.cells, _size);
    await _tester.tapAt(_origin + geometry.centerOf(cell));
  }

  /// The player taps a corner of the board's rectangle, where no cell is.
  Future<void> whenThePlayerTapsOffTheBoard() async {
    await _show();
    await _tester.tapAt(_origin + const Offset(2, 2));
  }

  /// The board reported exactly [cells], in order.
  void thenTheReportedCellsAre(List<HexCoord> cells) {
    expect(_reported, cells);
  }

  /// The board reported no cell.
  void thenNoCellIsReported() {
    expect(_reported, isEmpty);
  }

  Offset get _origin => _tester.getTopLeft(find.byKey(_key));

  Future<void> _show() async {
    if (_shown) return;
    _shown = true;
    await _tester.pumpWidget(
      Center(
        child: SizedBox.fromSize(
          size: _size,
          child: BoardView<HexCoord, String>(
            key: _key,
            board: _board,
            layout: _layout,
            painter: const _NoPainter(),
            onCellTap: _reported.add,
          ),
        ),
      ),
    );
  }
}

/// Paints nothing: the board's taps do not depend on what a cell shows.
final class _NoPainter implements CellPainter<String> {
  const _NoPainter();

  @override
  void paintCell(Canvas canvas, Path outline, String? content) {}
}
