import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../../adapters/presentation/game/game_screen_state.dart';
import '../board/board_preview.dart';

/// The cells the board draws for the preview of a Hexa Fit move (HF-02): the
/// piece of the move put on its anchor (D-92), only where there is a cell of
/// the figure. Whether it fits comes from the check (D-138).
///
/// A placed piece that is dragged over the figure previews its move the same
/// way (HF-04). `null` if the piece is not where the move needs it (in the
/// tray to be placed, on the figure to be moved) or no cell of it is on the
/// figure, and for a turn or taking a piece back, which have nothing to
/// preview.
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
    case MoveFitPiece(:final piece, :final anchor):
      final board = state.board;
      if (state.tray.contains(piece)) return null;
      final cells = [
        ...?board.topology.place(state.shapes[piece.value], anchor),
      ].where(board.contains);
      if (cells.isEmpty) return null;
      return BoardPreview(cells: cells, content: piece, valid: preview.isValid);
    case RotateFitPiece() || RemoveFitPiece():
      // A turn happens in the tray and a piece taken back leaves the figure:
      // there is nothing to show on it.
      return null;
  }
}
