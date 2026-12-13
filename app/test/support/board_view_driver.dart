import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/board/cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';

import 'mouse_gestures.dart';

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
  Size _size = const Size(360, 400);

  final _board = Board<HexCoord, String>.of(
    const HexTopology(),
    ShapeSpec(HexTopology.hexagon, const [4]),
  );
  final _reported = <HexCoord>[];
  final _paintedCells = <(HexCoord, String?)>[];
  bool _overlayPainted = false;
  Set<HexCoord> _hiddenCells = const {};
  double _verticalScale = 1;
  bool _withOverlay = false;
  bool _shown = false;

  /// Configures [cells] to be hidden on the board.
  BoardViewDriver givenHiddenCells(Set<HexCoord> cells) {
    _hiddenCells = cells;
    return this;
  }

  /// Configures [verticalScale] on the board.
  BoardViewDriver givenVerticalScale(double verticalScale) {
    _verticalScale = verticalScale;
    return this;
  }

  /// Configures an animated overlay painter on top of the board.
  BoardViewDriver givenAnOverlayPainter() {
    _withOverlay = true;
    return this;
  }

  /// Renders the board on screen as a precondition.
  Future<BoardViewDriver> givenTheBoardIsShown({
    Map<HexCoord, String> cells = const {},
  }) async {
    await _show(cells: cells);
    return this;
  }

  /// Renders the board on screen.
  Future<void> whenTheBoardIsShown({Map<HexCoord, String> cells = const {}}) =>
      _show(cells: cells);

  /// The player taps the center of [cell].
  Future<void> whenThePlayerTaps(HexCoord cell) async {
    await _show();
    await _tester.tapAt(_origin + _geometry(_board.cells).centerOf(cell));
  }

  /// The board resizes to [size] and the player clicks [cell] with a mouse.
  Future<void> whenResizedAndClickedWithMouse(Size size, HexCoord cell) async {
    _size = size;
    _shown = false;
    await _show();
    await _tester.clickWithMouse(
      _origin + _geometry(_board.cells).centerOf(cell),
    );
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

  /// The cell [cell] was painted with [content] (or `null` if hidden/empty).
  void thenTheCellWasPaintedWith(HexCoord cell, String? content) {
    final painted = _paintedCells.where((entry) => entry.$1 == cell).toList();
    expect(painted, isNotEmpty);
    expect(painted.last.$2, content);
  }

  /// The cells were painted in ascending `centerOf(cell).dy` order.
  void thenCellsWerePaintedInZOrder() {
    final geometry = BoardGeometry.fit(
      _layout,
      _board.cells,
      _size,
      verticalScale: _verticalScale,
    );
    expect(_paintedCells, hasLength(_board.cells.length));
    for (var i = 1; i < _paintedCells.length; i++) {
      final previousDy = geometry.centerOf(_paintedCells[i - 1].$1).dy;
      final currentDy = geometry.centerOf(_paintedCells[i].$1).dy;
      expect(previousDy, lessThanOrEqualTo(currentDy + 1e-6));
    }
  }

  /// The overlay painter ran on top of the board.
  void thenTheOverlayWasPainted() {
    expect(_overlayPainted, isTrue);
  }

  BoardGeometry<HexCoord> _geometry(Iterable<HexCoord> cells) =>
      BoardGeometry.fit(_layout, cells, _size, verticalScale: _verticalScale);

  Offset get _origin => _tester.getTopLeft(find.byKey(_key));

  Future<void> _show({Map<HexCoord, String> cells = const {}}) async {
    if (_shown) return;
    _shown = true;
    _paintedCells.clear();
    _overlayPainted = false;
    final board = cells.isEmpty ? _board : _board.withCells(cells);
    final geometry = BoardGeometry.fit(
      _layout,
      board.cells,
      _size,
      verticalScale: _verticalScale,
    );
    await _tester.pumpWidget(
      Center(
        child: SizedBox.fromSize(
          size: _size,
          child: BoardView<HexCoord, String>(
            key: _key,
            board: BoardSurface.fromEntries(board.cells, board.cell),
            layout: _layout,
            verticalScale: _verticalScale,
            hiddenCells: _hiddenCells,
            overlayPainter: _withOverlay
                ? (_) => _RecordingOverlay(() => _overlayPainted = true)
                : null,
            painter: _RecordingPainter(geometry, _paintedCells),
            onCellTap: _reported.add,
          ),
        ),
      ),
    );
  }
}

/// Records which cell and content were painted.
final class _RecordingPainter extends CellPainter<String> {
  const _RecordingPainter(this._geometry, this._painted);

  final BoardGeometry<HexCoord> _geometry;
  final List<(HexCoord, String?)> _painted;

  @override
  void paintCell(Canvas canvas, Path outline, String? content) {
    final cell = _geometry.cellAt(outline.getBounds().center);
    if (cell != null) _painted.add((cell, content));
  }
}

final class _RecordingOverlay extends CustomPainter {
  const _RecordingOverlay(this._onPaint);

  final VoidCallback _onPaint;

  @override
  void paint(Canvas canvas, Size size) => _onPaint();

  @override
  bool shouldRepaint(_RecordingOverlay oldDelegate) => true;
}
