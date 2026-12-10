import 'dart:ui';

/// Draws what is inside a cell for one variant (ARQ-A-06): a color in
/// Lines and Fit, a stack in Sort, a number in Merge.
///
/// The topology's layout gives the [outline]; the painter only fills it, so
/// the same painter works for any cell shape.
abstract class CellPainter<TCell extends Object> {
  /// Allows `const` subclasses.
  const CellPainter();

  /// Paints a cell with [outline] holding [content], or empty if `null`.
  void paintCell(Canvas canvas, Path outline, TCell? content);

  /// Paints a cell from its screen [polygon] vertices and [outline] holding
  /// [content], or empty if `null`. Defaults to [paintCell].
  void paintPolygon(
    Canvas canvas,
    List<Offset> polygon,
    Path outline,
    TCell? content,
  ) => paintCell(canvas, outline, content);
}
