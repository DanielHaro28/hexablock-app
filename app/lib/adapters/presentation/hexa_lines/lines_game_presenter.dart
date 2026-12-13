import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../game/coord_key_codec.dart';
import '../game/game_presentation_models.dart';
import '../game/game_presenter.dart';
import '../game/projected_game_presenter.dart';
import 'lines_presentation_models.dart';
import 'lines_projection_mapper.dart';

/// Engine-independent presenter contract for the Hexa Lines screen (T-35).
abstract interface class ILinesGamePresenter
    implements
        IGamePresenter<
          LinesColorVisual,
          LinesPreviewVisual,
          LinesEventVisual,
          LinesExtraVisual
        > {
  /// Requests a board preview for placing tray slot [trayIndex] at [anchorKey].
  Future<void> previewPiece({
    required int trayIndex,
    required String anchorKey,
  });

  /// Clears the active board preview.
  void clearPreview();

  /// Submits a move placing tray slot [trayIndex] at [anchorKey].
  Future<void> placePiece({required int trayIndex, required String anchorKey});
}

/// Layer 3 presenter for Hexa Lines translating opaque `coordKey` actions and
/// resolving board-clipped piece previews from the domain state (T-35).
final class LinesGamePresenter<C extends Coord>
    extends
        ProjectedGamePresenter<
          C,
          PieceColor,
          LinesMove<C>,
          LinesState<C>,
          LinesColorVisual,
          LinesEventVisual,
          LinesPreviewVisual,
          LinesExtraVisual,
          LinesColorVisual,
          LinesEventVisual,
          LinesPreviewVisual,
          LinesExtraVisual
        >
    implements ILinesGamePresenter {
  LinesGamePresenter({required super.cubit, required CoordKeyCodec<C> codec})
    : _codec = codec,
      super(
        decodeCell: codec.decode,
        projectionMapper: LinesProjectionMapper<C>(codec),
        presentationMapper: const LinesPresentationMapper(),
        previewResolver: (state, move, rejection) =>
            _resolvePreview(codec, state, move, rejection),
      );

  final CoordKeyCodec<C> _codec;

  @override
  Future<void> previewPiece({
    required int trayIndex,
    required String anchorKey,
  }) => previewDomainMove(PlacePiece<C>(trayIndex, _codec.decode(anchorKey)));

  @override
  void clearPreview() => clearDomainPreview();

  @override
  Future<void> placePiece({
    required int trayIndex,
    required String anchorKey,
  }) => submitDomainMove(PlacePiece<C>(trayIndex, _codec.decode(anchorKey)));

  static MovePreviewViewModel<LinesPreviewVisual>?
  _resolvePreview<C extends Coord>(
    CoordKeyCodec<C> codec,
    LinesState<C> state,
    LinesMove<C> move,
    RejectionReason? rejection,
  ) {
    if (move is! PlacePiece<C>) return null;
    if (move.trayIndex < 0 || move.trayIndex >= state.tray.length) return null;
    final piece = state.tray[move.trayIndex];
    if (piece == null) return null;
    final board = state.board;
    final cells = [...?piece.cellsAt(board.topology, move.anchor)]
        .where(board.contains)
        .map(codec.encode)
        .toList();
    if (cells.isEmpty) return null;
    return MovePreviewViewModel<LinesPreviewVisual>(
      move: LinesPreviewVisual(
        cells: cells,
        color: LinesColorVisual(piece.color.name),
      ),
      rejection: rejection == null
          ? null
          : RejectionViewModel(rejection.toString()),
    );
  }
}
