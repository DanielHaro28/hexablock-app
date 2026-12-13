import 'package:flutter/widgets.dart';

import '../board/board_drag_context.dart';
import '../board/board_geometry.dart';
import 'lines_drag.dart';

/// Callback for previewing or dropping a Hexa Lines piece at an opaque
/// `anchorKey` (T-35).
typedef LinesPieceAnchorCallback = void Function(
  int trayIndex,
  String anchorKey,
);

/// The board of Hexa Lines as the target of a dragged piece (HL-02).
final class LinesBoardTarget extends StatefulWidget {
  /// The target over [child], the board laid out by [geometry].
  const LinesBoardTarget({
    required this.geometry,
    required this.drag,
    required this.onPreview,
    required this.onClear,
    required this.onDrop,
    required this.child,
    super.key,
  });

  /// The board as it is laid out.
  final BoardGeometry<String> geometry;

  /// How a dragged piece is drawn.
  final BoardDragContext<String> drag;

  /// Shows whether a move would be played.
  final LinesPieceAnchorCallback onPreview;

  /// Stops showing a preview.
  final VoidCallback onClear;

  /// Plays a move.
  final LinesPieceAnchorCallback onDrop;

  /// The drawn board.
  final Widget child;

  @override
  State<LinesBoardTarget> createState() => _LinesBoardTargetState();
}

final class _LinesBoardTargetState extends State<LinesBoardTarget> {
  /// The last move previewed, so a move inside the same cell asks nothing.
  (int, String)? _shown;

  @override
  Widget build(BuildContext context) => DragTarget<LinesDragged>(
    onMove: (details) => _show(_moveOf(details)),
    onLeave: (_) => _show(null),
    onAcceptWithDetails: (details) {
      final move = _moveOf(details);
      _shown = null;
      if (move == null) {
        widget.onClear();
      } else {
        widget.onDrop(move.$1, move.$2);
      }
    },
    builder: (context, _, _) => widget.child,
  );

  void _show((int, String)? move) {
    if (move == _shown) return;
    _shown = move;
    if (move == null) {
      widget.onClear();
    } else {
      widget.onPreview(move.$1, move.$2);
    }
  }

  /// The move of the dragged piece with its first cell where it is now, or
  /// `null` if that point is not a cell of the board.
  (int, String)? _moveOf(DragTargetDetails<LinesDragged> details) {
    if (context.findRenderObject() case final RenderBox box) {
      final drag = widget.drag.dragOf(details.data.piece.cells);
      final point = box.globalToLocal(details.offset + drag.anchorCenter);
      final anchor = widget.geometry.cellAt(point);
      if (anchor != null) return (details.data.trayIndex, anchor);
    }
    return null;
  }
}
