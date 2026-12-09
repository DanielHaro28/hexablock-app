import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

/// What a tray slot gives the board while its piece is dragged (HF-02).
final class FitDragged<C extends Coord> {
  /// The piece [piece], with the orientation [shape] it has now.
  const FitDragged(this.piece, this.shape);

  /// The dragged piece.
  final PieceId piece;

  /// Its cells in the orientation it has in the tray.
  final Shape<C> shape;
}
