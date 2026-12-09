import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

/// What a tray slot gives the board while its piece is dragged.
final class LinesDragged<C extends Coord> {
  /// The piece of slot [trayIndex].
  const LinesDragged(this.trayIndex, this.piece);

  /// The tray slot the piece comes from (D-133).
  final int trayIndex;

  /// The dragged piece.
  final LinesPiece<C> piece;
}
