import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';

/// What a tray slot gives the board while its piece is dragged.
final class LinesDragged {
  /// The piece of slot [trayIndex].
  const LinesDragged(this.trayIndex, this.piece);

  /// The tray slot the piece comes from (D-133).
  final int trayIndex;

  /// The dragged piece.
  final LinesPieceVisual piece;
}
