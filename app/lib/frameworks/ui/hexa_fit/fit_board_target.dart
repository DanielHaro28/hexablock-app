import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../board/board_drag_context.dart';
import 'fit_drag.dart';

/// The screen of Hexa Fit as the target of a dragged piece (HF-02).
///
/// While a piece is over the screen, the cell under the piece's first cell
/// is the anchor (D-92): [onPreview] receives the move each time the anchor
/// changes, and [onClear] when the piece is not over a cell of the figure.
/// Letting the piece go plays the move with [onDrop]; whether it fits is for
/// the rules (RN-HF-30): a rejected move changes nothing and the piece
/// stays in the tray, and so does one dropped off the figure (RN-HF-34).
///
/// A piece dragged from the figure (HF-04) is moved to the anchor, and
/// stays where it was if the move is rejected (RN-HF-33); dropped off the
/// figure it goes back to the tray (RN-HF-32, 34).
///
/// It covers the whole screen and not only the figure: the finger holds the
/// piece below it, so with large cells the finger can be under the figure
/// while the piece is over it, and a target the size of the figure would
/// not see it.
final class FitBoardTarget<C extends Coord> extends StatefulWidget {
  /// The target over [child], the screen of a game whose board is laid out
  /// as [drag] says.
  const FitBoardTarget({
    required this.boardKey,
    required this.dragOf,
    required this.onPreview,
    required this.onClear,
    required this.onDrop,
    required this.child,
    super.key,
  });

  /// The key of the drawn board, to find where it is on the screen.
  final GlobalKey boardKey;

  /// How a dragged piece is drawn, and the board once it is laid out, or
  /// `null` before the first state brings the topology.
  final BoardDragContext<C>? Function() dragOf;

  /// Shows whether a move would be played.
  final ValueChanged<FitMove<C>> onPreview;

  /// Stops showing a preview.
  final VoidCallback onClear;

  /// Plays a move.
  final ValueChanged<FitMove<C>> onDrop;

  /// The screen.
  final Widget child;

  @override
  State<FitBoardTarget<C>> createState() => _FitBoardTargetState<C>();
}

final class _FitBoardTargetState<C extends Coord>
    extends State<FitBoardTarget<C>> {
  /// The last move previewed, so a move inside the same cell asks nothing.
  FitMove<C>? _shown;

  @override
  Widget build(BuildContext context) => DragTarget<FitDragged<C>>(
    onMove: (details) => _show(_moveOf(details)),
    onLeave: (_) => _show(null),
    onAcceptWithDetails: (details) {
      final move = _moveOf(details);
      _shown = null;
      widget.onClear();
      if (move != null) widget.onDrop(move);
    },
    builder: (context, _, _) => widget.child,
  );

  void _show(FitMove<C>? move) {
    // Taking a piece back has nothing to preview.
    final shown = move is RemoveFitPiece<C> ? null : move;
    if (shown == _shown) return;
    _shown = shown;
    if (shown == null) {
      widget.onClear();
    } else {
      widget.onPreview(shown);
    }
  }

  /// The move of the dragged piece with its first cell where it is now. If
  /// that point is not a cell of the figure, taking the piece back if it was
  /// placed (RN-HF-34) and `null`, nothing to do, if it came from the tray.
  FitMove<C>? _moveOf(DragTargetDetails<FitDragged<C>> details) {
    final shared = widget.dragOf();
    final geometry = shared?.board;
    final box = widget.boardKey.currentContext?.findRenderObject();
    if (shared != null && geometry != null && box is RenderBox) {
      final drag = shared.dragOf(details.data.shape.cells);
      final point = box.globalToLocal(details.offset + drag.anchorCenter);
      final anchor = geometry.cellAt(point);
      if (anchor != null) {
        return details.data.placed
            ? MoveFitPiece(details.data.piece, anchor)
            : PlaceFitPiece(details.data.piece, anchor);
      }
    }
    return details.data.placed ? RemoveFitPiece(details.data.piece) : null;
  }
}
