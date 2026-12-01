import 'package:flutter/painting.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_colors.dart';
import '../board/cell_painter.dart';

/// Draws a Hexa Merge cell: empty, or a tile with its value (RN-HM-01).
///
/// The tile takes the color of its value (`merge-2` … `merge-256`); from
/// 512 the colors repeat and the tile has an ink ring, so two tiles of the
/// same color never look alike (design decision 6). The number is always
/// ink, which reads on every pastel (contraste.md), and smaller with four
/// digits or more (HexCell).
final class MergeCellPainter implements CellPainter<Tile> {
  /// The painter.
  const MergeCellPainter();

  /// The height of the number, as a part of the height of the cell: 22 on
  /// a cell of radius 34 (handoff-flutter.md).
  static const numberScale = 22 / 68;

  /// The height of a number of four digits or more: 16 on that cell.
  static const longNumberScale = 16 / 68;

  /// The width of the ring of a tile of 512 or more, as a part of the
  /// height of the cell: 3 on a cell of radius 34.
  static const ringScale = 3 / 68;

  @override
  void paintCell(Canvas canvas, Path outline, Tile? content) {
    if (content == null) {
      canvas.drawPath(outline, Paint()..color = AppColors.emptyCell);
      return;
    }
    final value = content.value;
    final height = outline.getBounds().height;
    canvas.drawPath(outline, Paint()..color = AppColors.mergeTile(value));
    if (hasRing(value)) {
      canvas.drawPath(
        outline,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = height * ringScale,
      );
    }
    _paintNumber(canvas, outline.getBounds(), value);
  }

  /// Whether a tile of [value] has the ink ring (design decision 6).
  static bool hasRing(int value) => value >= AppColors.mergeRingFrom;

  void _paintNumber(Canvas canvas, Rect cell, int value) {
    final text = '$value';
    final scale = text.length >= 4 ? longNumberScale : numberScale;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: AppColors.ink,
          fontSize: cell.height * scale,
          fontWeight: FontWeight.w800,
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
