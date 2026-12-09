import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../../adapters/presentation/game/game_screen_state.dart';
import '../board/board_preview.dart';

/// The cells the board draws for the preview of a Hexa Fit move (HF-02): the
/// piece of the move put on its anchor (D-92), only where there is a cell of
/// the figure. Whether it fits comes from the check (D-138).
///
/// `null` if the piece is not in the tray or no cell of it is on the figure,
/// and for a turn, which has nothing to preview.
BoardPreview<C, PieceId>? fitPreviewOf<C extends Coord>(
  FitState<C> state,
  MovePreview<FitMove<C>> preview,
) {
  final FitMove<C> move = preview.move;
  switch (move) {
    case PlaceFitPiece(:final piece, :final anchor):
      if (!state.tray.contains(piece)) return null;
      final board = state.board;
      final cells = [
        ...?board.topology.place(state.shapes[piece.value], anchor),
      ].where(board.contains);
      if (cells.isEmpty) return null;
      return BoardPreview(cells: cells, content: piece, valid: preview.isValid);
    case RotateFitPiece():
      // A turn happens in the tray: there is nothing to show on the figure.
      return null;
  }
}
