/// What a tray slot, or a piece placed on the figure, gives the board while
/// its piece is dragged (HF-02, HF-04, T-35).
final class FitDragged {
  /// The piece [pieceId], with the orientation [cells] it has now, dragged
  /// from the figure if [placed] and from the tray if not.
  const FitDragged(this.pieceId, this.cells, {this.placed = false});

  /// The dragged piece identifier.
  final int pieceId;

  /// Its cells in the orientation it has now, as opaque `coordKey`s.
  final List<String> cells;

  /// Whether the piece was placed on the figure when the drag started.
  final bool placed;
}
