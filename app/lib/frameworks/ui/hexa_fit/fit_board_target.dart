import 'package:flutter/widgets.dart';

import '../board/board_drag_context.dart';
import 'fit_drag.dart';

/// Callback for previewing or dropping a Hexa Fit piece at [anchorKey] (T-35).
typedef FitPieceAnchorCallback = void Function(
  int pieceId,
  String anchorKey, {
  required bool placed,
});

/// The screen of Hexa Fit as the target of a dragged piece (HF-02, T-35).
final class FitBoardTarget extends StatefulWidget {
  /// The target over [child], the screen of a game whose board is laid out
  /// as [dragOf] says.
  const FitBoardTarget({
    required this.boardKey,
    required this.dragOf,
    required this.onPreview,
    required this.onClear,
    required this.onDrop,
    required this.onRemove,
    required this.child,
    super.key,
  });

  /// The key of the drawn board, to find where it is on the screen.
  final GlobalKey boardKey;

  /// How a dragged piece is drawn, and the board once it is laid out, or
  /// `null` before the first state arrives.
  final BoardDragContext<String>? Function() dragOf;

  /// Shows whether a move would be played.
  final FitPieceAnchorCallback onPreview;

  /// Stops showing a preview.
  final VoidCallback onClear;

  /// Plays a place or move action.
  final FitPieceAnchorCallback onDrop;

  /// Removes a placed piece back to the tray.
  final ValueChanged<int> onRemove;

  /// The screen.
  final Widget child;

  @override
  State<FitBoardTarget> createState() => _FitBoardTargetState();
}

final class _FitBoardTargetState extends State<FitBoardTarget> {
  /// The last move previewed, so a move inside the same cell asks nothing.
  (int, String, bool)? _shown;

  @override
  Widget build(BuildContext context) => DragTarget<FitDragged>(
    onMove: (details) => _show(_targetOf(details)),
    onLeave: (_) => _show(null),
    onAcceptWithDetails: (details) {
      final target = _targetOf(details);
      _shown = null;
      widget.onClear();
      if (target != null) {
        widget.onDrop(target.$1, target.$2, placed: target.$3);
      } else if (details.data.placed) {
        widget.onRemove(details.data.pieceId);
      }
    },
    builder: (context, _, _) => widget.child,
  );

  void _show((int, String, bool)? target) {
    if (target == _shown) return;
    _shown = target;
    if (target == null) {
      widget.onClear();
    } else {
      widget.onPreview(target.$1, target.$2, placed: target.$3);
    }
  }

  /// The target `(pieceId, anchorKey, placed)` under the piece's first cell,
  /// or `null` if off the figure.
  (int, String, bool)? _targetOf(DragTargetDetails<FitDragged> details) {
    final shared = widget.dragOf();
    final geometry = shared?.board;
    final box = widget.boardKey.currentContext?.findRenderObject();
    if (shared != null && geometry != null && box is RenderBox) {
      final drag = shared.dragOf(details.data.cells);
      final point = box.globalToLocal(details.offset + drag.anchorCenter);
      final anchor = geometry.cellAt(point);
      if (anchor != null) {
        return (details.data.pieceId, anchor, details.data.placed);
      }
    }
    return null;
  }
}
