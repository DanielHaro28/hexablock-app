import 'package:flutter/widgets.dart';

import 'piece_drag.dart';

/// A piece that is dragged from below the finger and looks for its target
/// where its anchor cell is, not where the finger is (HL-02, D-92).
///
/// The finger holds the piece under it, so while the anchor is on the last
/// rows of the board the finger is already below the board: a target as
/// large as the board would not see it. It knows no variant.
final class AnchoredDraggable<T extends Object> extends Draggable<T> {
  /// Drags [data] as [dragOf] draws it when the drag starts.
  AnchoredDraggable({
    required this.dragOf,
    required T super.data,
    required super.feedback,
    required super.child,
    super.childWhenDragging,
    super.onDragEnd,
    super.key,
  }) : super(dragAnchorStrategy: (_, _, _) => dragOf().grip);

  /// How the piece is drawn, at the scale the board has now.
  final PieceDrag Function() dragOf;

  /// From the finger to the center of the anchor cell. Read when the drag
  /// starts, once the board is laid out.
  @override
  Offset get feedbackOffset {
    final drag = dragOf();
    return drag.anchorCenter - drag.grip;
  }
}
