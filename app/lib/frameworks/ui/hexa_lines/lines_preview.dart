import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../board/board_preview.dart';

/// The cells the board draws for the preview of a Hexa Lines move (HL-02):
/// already clipped to the board and paired with validity by the presenter
/// (D-138, T-35).
BoardPreview<String, LinesColorVisual>? linesPreviewOf(
  LinesExtraVisual _,
  MovePreviewViewModel<LinesPreviewVisual> preview,
) {
  final cells = preview.move.cells;
  if (cells.isEmpty) return null;
  return BoardPreview(
    cells: cells,
    content: preview.move.color,
    valid: preview.isValid,
  );
}
