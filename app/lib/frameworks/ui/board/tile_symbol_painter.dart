import 'dart:math' as math;
import 'dart:ui';

import '../../theme/app_sizes.dart';

/// The shape each tile color carries, so no two colors are told apart by
/// color alone (RNF-51, D-147).
enum TileSymbol { circle, drop, star, triangle, leaf, rhombus, square, flower }

/// Draws the symbol of a tile color, shared by every variant that draws
/// colored tiles so a new one does not have to draw its own (RNF-03). A
/// screen gets it from `TileSymbolScope`, which knows whether the player hid
/// the symbols (RN-COM-117).
final class TileSymbolPainter {
  /// A painter that draws the symbols, or nothing if not [visible].
  const TileSymbolPainter({required this.visible});

  /// Whether the symbols are drawn.
  final bool visible;

  static const double _starInner = 0.45;
  static const int _points = 5;
  static const double _petalOrbit = 0.56;
  static const double _petalRadius = 0.44;
  static const double _flowerEye = 0.2;
  static const double _squareSide = 0.82;
  static const double _squareCorner = 0.2;
  static const double _rhombusWidth = 0.78;

  /// The symbol of the color named [colorName] in the configuration (D-131),
  /// or `null` if the design has none for it.
  static TileSymbol? symbolOf(String colorName) => switch (colorName) {
    'pink' => TileSymbol.circle,
    'blue' => TileSymbol.drop,
    'yellow' => TileSymbol.star,
    'orange' => TileSymbol.triangle,
    'teal' => TileSymbol.leaf,
    'purple' => TileSymbol.rhombus,
    'green' => TileSymbol.square,
    'red' => TileSymbol.flower,
    _ => null,
  };

  /// The average of the vertices of [polygon]: where the symbol of a cell of
  /// any shape goes (RNF-04).
  static Offset centroidOf(List<Offset> polygon) => polygon.isEmpty
      ? Offset.zero
      : polygon.fold(Offset.zero, (sum, point) => sum + point) /
            polygon.length.toDouble();

  /// Draws the symbol of [colorName] in a square of [size] pixels around
  /// [center], in a faded [ink]. A color with no symbol draws nothing.
  void paint(
    Canvas canvas, {
    required Offset center,
    required double size,
    required String colorName,
    required Color ink,
  }) {
    final symbol = symbolOf(colorName);
    if (!visible || symbol == null || size <= 0) return;
    canvas.drawPath(
      _pathOf(symbol, center, size / 2),
      Paint()..color = ink.withValues(alpha: AppSizes.tileSymbolOpacity),
    );
  }

  /// Draws the symbol of [colorName] at [center] of the cell with [outline],
  /// sized to the cell.
  void paintOnCell(
    Canvas canvas,
    Path outline, {
    required Offset center,
    required String colorName,
    required Color ink,
  }) => paint(
    canvas,
    center: center,
    size: outline.getBounds().shortestSide * AppSizes.tileSymbolShare,
    colorName: colorName,
    ink: ink,
  );

  @override
  bool operator ==(Object other) =>
      other is TileSymbolPainter && other.visible == visible;

  @override
  int get hashCode => visible.hashCode;

  static Path _pathOf(TileSymbol symbol, Offset c, double r) {
    Offset at(double x, double y) => c + Offset(x * r, y * r);
    switch (symbol) {
      case TileSymbol.circle:
        return Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.82));
      case TileSymbol.drop:
        final top = at(0, -1);
        final bulb = Rect.fromCircle(center: at(0, 0.3), radius: r * 0.68);
        return Path()
          ..moveTo(top.dx, top.dy)
          ..arcTo(bulb, -math.pi / 6, math.pi * 4 / 3, false)
          ..close();
      case TileSymbol.star:
        return Path()..addPolygon([
          for (var i = 0; i < _points * 2; i++)
            c +
                Offset.fromDirection(
                  -math.pi / 2 + i * math.pi / _points,
                  i.isEven ? r : r * _starInner,
                ),
        ], true);
      case TileSymbol.triangle:
        return Path()
          ..addPolygon([at(0, -0.9), at(0.95, 0.75), at(-0.95, 0.75)], true);
      case TileSymbol.leaf:
        final base = at(-0.8, 0.8);
        final tip = at(0.8, -0.8);
        final upper = at(-0.8, -0.7);
        final lower = at(0.8, 0.7);
        return Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(upper.dx, upper.dy, tip.dx, tip.dy)
          ..quadraticBezierTo(lower.dx, lower.dy, base.dx, base.dy)
          ..close();
      case TileSymbol.rhombus:
        return Path()..addPolygon([
          at(0, -1),
          at(_rhombusWidth, 0),
          at(0, 1),
          at(-_rhombusWidth, 0),
        ], true);
      case TileSymbol.square:
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: c, radius: r * _squareSide),
            Radius.circular(r * _squareCorner),
          ),
        );
      case TileSymbol.flower:
        var petals = Path();
        for (var i = 0; i < _points; i++) {
          final petal = Path()
            ..addOval(
              Rect.fromCircle(
                center:
                    c +
                    Offset.fromDirection(
                      -math.pi / 2 + i * 2 * math.pi / _points,
                      r * _petalOrbit,
                    ),
                radius: r * _petalRadius,
              ),
            );
          petals = Path.combine(PathOperation.union, petals, petal);
        }
        final eye = Path()
          ..addOval(Rect.fromCircle(center: c, radius: r * _flowerEye));
        return Path.combine(PathOperation.difference, petals, eye);
    }
  }
}
