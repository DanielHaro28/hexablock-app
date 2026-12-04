import 'package:flutter/painting.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../board/cell_painter.dart';

/// Draws a Hexa Merge cell with the [HexaColors] of the theme: empty, or a
/// tile with its value (RN-HM-01).
///
/// The tile takes the color of its value (`merge-2` … `merge-256`); from
/// 512 the colors repeat and the tile has an ink ring, so two tiles of the
/// same color never look alike (design decision 6). The number is always
/// ink, which reads on every pastel (contraste.md), and smaller with four
/// digits or more (HexCell).
final class MergeCellPainter implements CellPainter<Tile> {
  /// The painter, with the [_colors] of the theme.
  const MergeCellPainter(this._colors);

  final HexaColors _colors;

  /// The height of the number, as a part of the height of the cell: 22 on
  /// a cell of radius 34 (handoff-flutter.md).
  static const numberScale = 22 / 68;

  /// The height of a number of four digits or more: 16 on that cell.
  static const longNumberScale = 16 / 68;

  /// The width of the ring of a tile of 512 or more, as a part of the
  /// height of the cell: the board border (3) on a cell of radius 34.
  static const ringScale = HexaBorders.board / 68;

  /// The tile colors from 2 up, in order (design decision 6): butter,
  /// peach, rose, coral, lilac, sky, mint and sage.
  static final List<Color Function(HexaColors colors)> _scale = [
    (colors) => colors.merge2,
    (colors) => colors.merge4,
    (colors) => colors.merge8,
    (colors) => colors.merge16,
    (colors) => colors.merge32,
    (colors) => colors.merge64,
    (colors) => colors.merge128,
    (colors) => colors.merge256,
  ];

  /// The first value whose tile has an ink ring: the one after the last
  /// color of the scale, where the colors start again (design decision 6).
  static final int ringFrom = 1 << (_scale.length + 1);

  /// Whether a tile of [value] has the ink ring (design decision 6).
  static bool hasRing(int value) => value >= ringFrom;

  /// The color of a tile of [value] in [colors], a power of 2 from 2 up
  /// (RN-HM-01; `Tile` refuses any other value): 2 takes the first color of
  /// the scale and each doubling the next one.
  static Color tileColor(HexaColors colors, int value) =>
      _scale[(value.bitLength - 2) % _scale.length](colors);

  @override
  void paintCell(Canvas canvas, Path outline, Tile? content) {
    if (content == null) {
      canvas.drawPath(outline, Paint()..color = _colors.cellEmpty);
      return;
    }
    final value = content.value;
    final bounds = outline.getBounds();
    canvas.drawPath(outline, Paint()..color = tileColor(_colors, value));
    if (hasRing(value)) _paintRing(canvas, outline, bounds.height);
    _paintNumber(canvas, bounds, value);
  }

  /// Draws the ring inside the [outline] only: a stroke is centered on its
  /// path, so it is clipped and drawn twice as wide, and no part of it
  /// covers a neighbor cell.
  void _paintRing(Canvas canvas, Path outline, double height) {
    canvas
      ..save()
      ..clipPath(outline)
      ..drawPath(
        outline,
        Paint()
          ..color = _colors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * height * ringScale,
      )
      ..restore();
  }

  void _paintNumber(Canvas canvas, Rect cell, int value) {
    final text = '$value';
    final long = text.length >= 4;
    final style = long ? HexaTypography.numberSm : HexaTypography.subtitle;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(
          color: _colors.ink,
          fontSize: cell.height * (long ? longNumberScale : numberScale),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: cell.width);
    painter
      ..paint(
        canvas,
        cell.center - Offset(painter.width / 2, painter.height / 2),
      )
      ..dispose();
  }
}
