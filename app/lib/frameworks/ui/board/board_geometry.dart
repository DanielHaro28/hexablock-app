import 'dart:math' as math;
import 'dart:ui';

import 'package:hexa_engine/hexa_engine.dart';

import 'topology_layout.dart';

/// A set of cells laid out on a rectangle of the screen: the board or a
/// piece (ARQ-A-06).
///
/// It scales the [TopologyLayout] so the cells fill the rectangle and
/// centers them. An optional [verticalScale] foreshortens the vertical axis
/// while keeping [cellAt] synchronized with drawing. It turns a cell into a
/// screen position and back, so a tap or a drop becomes a typed cell `C` and
/// never a loose index (ARQ-02 §3.2).
final class BoardGeometry<C extends Coord> {
  BoardGeometry._(
    this._layout,
    this._cells,
    this.scale,
    this._origin, {
    required this.verticalScale,
  });

  /// The [cells] of [layout] as large as they fit in [size], centered.
  ///
  /// [verticalScale] defaults to `1.0` and must be positive.
  /// Throws an [ArgumentError] if [cells] is empty or [verticalScale] <= 0.
  factory BoardGeometry.fit(
    TopologyLayout<C> layout,
    Iterable<C> cells,
    Size size, {
    double verticalScale = 1,
  }) {
    final all = Set<C>.unmodifiable(cells);
    if (all.isEmpty) throw ArgumentError.value(cells, 'cells', 'is empty');
    if (!verticalScale.isFinite || verticalScale <= 0) {
      throw ArgumentError.value(verticalScale, 'verticalScale', 'must be > 0');
    }
    final extent = _extentOf(layout, all);
    final scale = math.min(
      size.width / extent.width,
      size.height / (extent.height * verticalScale),
    );
    final drawnWidth = extent.width * scale;
    final drawnHeight = extent.height * scale * verticalScale;
    final origin = Offset(
      (size.width - drawnWidth) / 2 - extent.left * scale,
      (size.height - drawnHeight) / 2 - extent.top * scale * verticalScale,
    );
    return BoardGeometry._(
      layout,
      all,
      scale,
      origin,
      verticalScale: verticalScale,
    );
  }

  /// The [cells] of [layout] at [scale] pixels per layout unit, with the
  /// top left corner of their [bounds] at the origin: a piece drawn as large
  /// as the board's cells (HL-02).
  ///
  /// Throws an [ArgumentError] if [cells] is empty or [verticalScale] <= 0.
  factory BoardGeometry.atScale(
    TopologyLayout<C> layout,
    Iterable<C> cells,
    double scale, {
    double verticalScale = 1,
  }) {
    final all = Set<C>.unmodifiable(cells);
    if (all.isEmpty) throw ArgumentError.value(cells, 'cells', 'is empty');
    if (!verticalScale.isFinite || verticalScale <= 0) {
      throw ArgumentError.value(verticalScale, 'verticalScale', 'must be > 0');
    }
    final extent = _extentOf(layout, all);
    return BoardGeometry._(
      layout,
      all,
      scale,
      Offset(-extent.left * scale, -extent.top * scale * verticalScale),
      verticalScale: verticalScale,
    );
  }

  final TopologyLayout<C> _layout;
  final Set<C> _cells;
  final Offset _origin;
  List<C>? _sortedCells;

  /// Screen pixels per layout unit: the distance from a cell's center to
  /// its corners.
  final double scale;

  /// Optional vertical foreshortening factor (`1.0` for flat 2D).
  final double verticalScale;

  /// The rectangle the cells take on the screen.
  Rect get bounds {
    final extent = _extentOf(_layout, _cells);
    return Rect.fromPoints(
      _toScreen(extent.topLeft),
      _toScreen(extent.bottomRight),
    );
  }

  /// The center of [cell] on the screen.
  Offset centerOf(C cell) => _toScreen(_layout.centerOf(cell));

  /// The polygon vertices of [cell] on the screen for any N-gon topology,
  /// shrunk by [gap] (a fraction of the cell) so neighboring cells do not
  /// touch.
  List<Offset> polygonOf(C cell, {double gap = 0}) {
    final center = _layout.centerOf(cell);
    return [
      for (final corner in _layout.cornersOf(cell))
        _toScreen(center + (corner - center) * (1 - gap)),
    ];
  }

  /// The outline of [cell] on the screen, shrunk by [gap] (a fraction of
  /// the cell) so neighboring cells do not touch.
  Path outlineOf(C cell, {double gap = 0}) =>
      Path()..addPolygon(polygonOf(cell, gap: gap), true);

  /// Returns [cells] ordered back-to-front by ascending `centerOf(cell).dy`
  /// (breaking ties by `dx` for deterministic painting).
  List<C> sortedByDepth(Iterable<C> cells) {
    if (identical(cells, _cells) ||
        (cells is Set<C> &&
            cells.length == _cells.length &&
            cells.containsAll(_cells))) {
      return _sortedCells ??= _sortByDepth(_cells);
    }
    return _sortByDepth(cells);
  }

  List<C> _sortByDepth(Iterable<C> cells) {
    final ordered = List<C>.of(cells);
    ordered.sort((a, b) {
      final ca = centerOf(a);
      final cb = centerOf(b);
      final byY = ca.dy.compareTo(cb.dy);
      return byY != 0 ? byY : ca.dx.compareTo(cb.dx);
    });
    return List<C>.unmodifiable(ordered);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BoardGeometry<C> &&
          other._layout == _layout &&
          other.scale == scale &&
          other.verticalScale == verticalScale &&
          other._origin == _origin &&
          other._cells.length == _cells.length &&
          other._cells.containsAll(_cells);

  @override
  int get hashCode => Object.hash(
    _layout,
    scale,
    verticalScale,
    _origin,
    Object.hashAllUnordered(_cells),
  );

  /// The cell under [point] of the screen, or `null` if it is not one of
  /// the cells.
  C? cellAt(Offset point) {
    final layoutPoint = Offset(
      (point.dx - _origin.dx) / scale,
      (point.dy - _origin.dy) / (scale * verticalScale),
    );
    final cell = _layout.cellAt(layoutPoint);
    return _cells.contains(cell) ? cell : null;
  }

  Offset _toScreen(Offset point) => Offset(
    _origin.dx + point.dx * scale,
    _origin.dy + point.dy * scale * verticalScale,
  );

  static Rect _extentOf<C extends Coord>(
    TopologyLayout<C> layout,
    Set<C> cells,
  ) {
    var left = double.infinity;
    var top = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.negativeInfinity;
    for (final cell in cells) {
      for (final corner in layout.cornersOf(cell)) {
        left = math.min(left, corner.dx);
        top = math.min(top, corner.dy);
        right = math.max(right, corner.dx);
        bottom = math.max(bottom, corner.dy);
      }
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }
}
