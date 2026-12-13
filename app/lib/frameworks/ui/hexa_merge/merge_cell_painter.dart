import 'package:flutter/painting.dart';

import '../../../adapters/presentation/hexa_merge/merge_presentation_models.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../board/cell_painter.dart';

/// Draws a Hexa Merge cell with the [HexaColors] of the theme: empty, or a
/// tile with its value (RN-HM-01, T-35).
final class MergeCellPainter extends CellPainter<MergeTileVisual> {
  /// The painter, with the [_colors] of the theme.
  const MergeCellPainter(this._colors);

  final HexaColors _colors;

  static const numberScale = 22 / 68;
  static const longNumberScale = 16 / 68;
  static const ringScale = HexaBorders.board / 68;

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

  static final int ringFrom = 1 << (_scale.length + 1);

  static bool hasRing(int value) => value >= ringFrom;

  static Color tileColor(HexaColors colors, int value) =>
      _scale[(value.bitLength - 2) % _scale.length](colors);

  @override
  void paintCell(Canvas canvas, Path outline, MergeTileVisual? content) {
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
