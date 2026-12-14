import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../board/anchored_draggable.dart';
import '../board/board_drag_context.dart';
import '../board/cells_painter.dart';
import '../board/shape_view.dart';
import '../board/tile_symbol_scope.dart';
import 'lines_cell_painter.dart';
import 'lines_drag.dart';
import 'lines_keys.dart';

/// The tray of Hexa Lines: three fixed slots (RN-HL-20, D-133) plus any
/// extra slots from a rescue drop.
final class LinesTray extends StatefulWidget {
  /// The view of [tray].
  const LinesTray({
    required this.tray,
    required this.drag,
    required this.onDragEnd,
    super.key,
  });

  /// The slots, `null` where a piece was placed.
  final List<LinesPieceVisual?> tray;

  /// How a dragged piece is drawn.
  final BoardDragContext<String> drag;

  /// Called when a drag ends.
  final VoidCallback onDragEnd;

  @override
  State<LinesTray> createState() => _LinesTrayState();
}

final class _LinesTrayState extends State<LinesTray>
    with SingleTickerProviderStateMixin {
  late final AnimationController _refillController = AnimationController(
    vsync: this,
    value: 1,
  );

  @override
  void didUpdateWidget(LinesTray oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldFilled = oldWidget.tray.where((p) => p != null).length;
    final newFilled = widget.tray.where((p) => p != null).length;
    final refilled = newFilled > oldFilled && newFilled == widget.tray.length;
    if (!refilled) return;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final staggerTotal =
        AppMotion.trayStagger * (widget.tray.length - 1).clamp(0, 10);
    final total = reduced
        ? AppMotion.reducedFade
        : AppMotion.spawn + staggerTotal;
    _refillController
      ..duration = total
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _refillController.dispose();
    super.dispose();
  }

  Widget _staggeredSlot(int index, Widget child) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final count = widget.tray.length;
    return AnimatedBuilder(
      animation: _refillController,
      builder: (context, builtChild) {
        final content = builtChild ?? child;
        if (!_refillController.isAnimating) return content;
        final double local;
        if (reduced || count <= 1) {
          local = _refillController.value;
        } else {
          final start = (index / count) * 0.45;
          local = ((_refillController.value - start) / 0.55).clamp(0.0, 1.0);
        }
        final opacity = Curves.easeOut.transform(local).clamp(0.0, 1.0);
        if (reduced) {
          return Opacity(opacity: opacity, child: content);
        }
        final scale = Curves.easeOutBack.transform(local).clamp(0.0, 1.1);
        return Opacity(
          opacity: opacity,
          child: Transform.scale(scale: scale, child: content),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, piece) in widget.tray.indexed) ...[
        if (index > 0) const SizedBox(width: HexaSpacing.s8),
        Expanded(
          child: switch (piece) {
            null => const _Slot(),
            final piece => _staggeredSlot(
              index,
              AnchoredDraggable<LinesDragged>(
                key: LinesKeys.piece(index),
                data: LinesDragged(index, piece),
                dragOf: () => widget.drag.dragOf(piece.cells),
                feedback: _Dragged(piece: piece, drag: widget.drag),
                childWhenDragging: const _Slot(dashed: true),
                onDragEnd: (_) => widget.onDragEnd(),
                child: _Slot(
                  child: ShapeView<String, LinesColorVisual>(
                    cells: piece.cells,
                    content: piece.color,
                    layout: widget.drag.layout,
                    painter: LinesCellPainter(
                      HexaColors.of(context),
                      TileSymbolScope.painterOf(context),
                    ),
                  ),
                ),
              ),
            ),
          },
        ),
      ],
    ],
  );
}

final class _Slot extends StatelessWidget {
  const _Slot({this.child, this.dashed = false});

  final Widget? child;
  final bool dashed;

  static const double _fill = 0.7;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final radius = HexaRadii.of(context).chip;
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        foregroundPainter: dashed
            ? _DashedOutline(color: colors.inkSoft, radius: radius)
            : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: switch (child) {
            null => const SizedBox.expand(),
            final child => FractionallySizedBox(
              widthFactor: _fill,
              heightFactor: _fill,
              child: child,
            ),
          },
        ),
      ),
    );
  }
}

final class _Dragged extends StatelessWidget {
  const _Dragged({required this.piece, required this.drag});

  final LinesPieceVisual piece;
  final BoardDragContext<String> drag;

  @override
  Widget build(BuildContext context) {
    final dragged = drag.dragOf(piece.cells);
    return CustomPaint(
      size: dragged.size,
      painter: CellsPainter<String, LinesColorVisual>(
        cells: piece.cells,
        geometry: dragged.geometry,
        contentOf: (_) => piece.color,
        painter: LinesCellPainter(
          HexaColors.of(context),
          TileSymbolScope.painterOf(context),
        ),
      ),
    );
  }
}

final class _DashedOutline extends CustomPainter {
  const _DashedOutline({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = HexaBorders.chip / 2;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(inset),
          Radius.circular(radius),
        ),
      );
    final dashes = Path();
    for (final metric in outline.computeMetrics()) {
      for (
        var start = 0.0;
        start < metric.length;
        start += AppSizes.dashLength + AppSizes.dashGap
      ) {
        dashes.addPath(
          metric.extractPath(start, start + AppSizes.dashLength),
          Offset.zero,
        );
      }
    }
    canvas.drawPath(
      dashes,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = HexaBorders.chip,
    );
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
