import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

/// What a tray slot, or a piece placed on the figure, gives the board while
/// its piece is dragged (HF-02, HF-04).
final class FitDragged<C extends Coord> {
  /// The piece [piece], with the orientation [shape] it has now, dragged
  /// from the figure if [placed] and from the tray if not.
  const FitDragged(this.piece, this.shape, {this.placed = false});

  /// The dragged piece.
  final PieceId piece;

  /// Its cells in the orientation it has now.
  final Shape<C> shape;

  /// Whether the piece was placed on the figure when the drag started: then
  /// letting it go over the figure moves it and off the figure takes it
  /// back to the tray (RN-HF-33, 34).
  final bool placed;
}
