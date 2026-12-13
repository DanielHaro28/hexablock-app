import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../board/board_preview.dart';

/// The cells the board draws for the preview of a Hexa Fit move (HF-02, HF-04):
/// already clipped to the figure and paired with validity by the presenter
/// (D-138, T-35).
BoardPreview<String, int>? fitPreviewOf(
  FitExtraVisual _,
  MovePreviewViewModel<FitPreviewVisual> preview,
) {
  final cells = preview.move.cells;
  if (cells.isEmpty || preview.move.pieceId < 0) return null;
  return BoardPreview(
    cells: cells,
    content: preview.move.pieceId,
    valid: preview.isValid,
  );
}
