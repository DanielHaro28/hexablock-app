import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/frameworks/ui/board/board_drag_context.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/board/cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/board/piece_drag.dart';
import 'package:hexablock_app/frameworks/ui/board/topology_layout.dart';

/// Engine-independent driver for `BoardView` + `BoardSurface.fromViewModel` +
/// `BoardDragContext` using opaque string keys (T-34, D-176).
final class DecoupledBoardDriver {
  DecoupledBoardDriver(this._tester);

  final WidgetTester _tester;

  static const _key = ValueKey<String>('decoupled-board');
  static const _layout = _SquareKeyLayout();
  static const _size = Size(300, 500);

  final _tapped = <String>[];
  PieceDrag<String>? _lastDrag;

  static final _cells = ['0,0', '1,0', '0,1', '1,1'];

  BoardSurface<String, String> get _surface => BoardSurface.fromViewModel(
    BoardViewModel<String>([
      for (final key in _cells)
        BoardCellViewModel<String>(
          coordKey: key,
          content: key == '0,0' ? 'filled' : null,
        ),
    ]),
  );

  Future<void> whenTheBoardIsShown() async {
    await _tester.pumpWidget(
      Center(
        child: SizedBox.fromSize(
          size: _size,
          child: BoardView<String, String>(
            key: _key,
            board: _surface,
            layout: _layout,
            painter: const _NoOpCellPainter(),
            onCellTap: _tapped.add,
          ),
        ),
      ),
    );
  }

  Future<void> whenThePlayerTapsNearEdgeOf(String coordKey) async {
    await whenTheBoardIsShown();
    final geometry = BoardGeometry.fit(_layout, _cells, _size);
    final polygon = geometry.polygonOf(coordKey);
    // Tap close to the first corner, safely inside the polygon boundary.
    final center = geometry.centerOf(coordKey);
    final nearEdge = Offset.lerp(center, polygon.first, 0.8)!;
    await _tester.tapAt(_origin + nearEdge);
  }

  Future<void> whenThePlayerTapsOutsideAllCells() async {
    await whenTheBoardIsShown();
    await _tester.tapAt(_origin + const Offset(2, 2));
  }

  void whenDraggingPiece(List<String> cells) {
    final drag = BoardDragContext<String>(
      _layout,
      anchorOf: (pieceCells) => pieceCells.first,
    );
    drag.board = BoardGeometry.fit(_layout, _cells, _size);
    _lastDrag = drag.dragOf(cells);
  }

  void thenTappedCellsAre(List<String> expected) {
    expect(_tapped, expected);
  }

  void thenDragAnchorIsCenteredOnFirstCell(List<String> cells) {
    final drag = _lastDrag!;
    expect(drag.anchorCenter, drag.geometry.centerOf(cells.first));
    expect(drag.grip.dx, closeTo(drag.size.width / 2, 1e-6));
    expect(drag.grip.dy, greaterThan(drag.size.height));
  }

  Offset get _origin => _tester.getTopLeft(find.byKey(_key));
}

final class _SquareKeyLayout implements TopologyLayout<String> {
  const _SquareKeyLayout();

  static (int, int) _parse(String key) {
    final parts = key.split(',');
    return (int.parse(parts[0]), int.parse(parts[1]));
  }

  @override
  Offset centerOf(String cell) {
    final (x, y) = _parse(cell);
    return Offset(x * 2.0, y * 2.0);
  }

  @override
  List<Offset> cornersOf(String cell) {
    final c = centerOf(cell);
    return [
      Offset(c.dx - 1, c.dy - 1),
      Offset(c.dx + 1, c.dy - 1),
      Offset(c.dx + 1, c.dy + 1),
      Offset(c.dx - 1, c.dy + 1),
    ];
  }

  @override
  String cellAt(Offset point) {
    final x = (point.dx / 2.0).round();
    final y = (point.dy / 2.0).round();
    return '$x,$y';
  }
}

final class _NoOpCellPainter extends CellPainter<String> {
  const _NoOpCellPainter();

  @override
  void paintCell(Canvas canvas, Path outline, String? content) {}
}
