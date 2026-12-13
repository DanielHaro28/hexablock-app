import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../game/coord_key_codec.dart';
import '../game/game_presentation_models.dart';
import '../game/game_presenter.dart';
import '../game/projected_game_presenter.dart';
import 'fit_presentation_models.dart';
import 'fit_projection_mapper.dart';

/// Engine-independent presenter contract for the Hexa Fit screen (T-35).
abstract interface class IFitGamePresenter
    implements
        IGamePresenter<int, FitPreviewVisual, FitEventVisual, FitExtraVisual> {
  /// Requests a board preview for placing tray [pieceId] at [anchorKey].
  Future<void> previewPlace({required int pieceId, required String anchorKey});

  /// Requests a board preview for moving placed [pieceId] to [anchorKey].
  Future<void> previewMove({required int pieceId, required String anchorKey});

  /// Clears the active board preview.
  void clearPreview();

  /// Submits placing tray [pieceId] at [anchorKey].
  Future<void> placePiece({required int pieceId, required String anchorKey});

  /// Submits moving placed [pieceId] to [anchorKey].
  Future<void> movePiece({required int pieceId, required String anchorKey});

  /// Submits removing placed [pieceId] back to the tray.
  Future<void> removePiece(int pieceId);

  /// Submits rotating tray [pieceId] by the topology's primary step.
  Future<void> rotatePiece(int pieceId);

  /// Credited played time (active time minus Hourglass freeze, RN-HF-92).
  Duration currentPlayedTime();
}

/// Layer 3 presenter for Hexa Fit translating opaque `coordKey` actions,
/// computing star previews, and resolving board-clipped previews (T-35).
final class FitGamePresenter<C extends Coord>
    extends
        ProjectedGamePresenter<
          C,
          PieceId,
          FitMove<C>,
          FitState<C>,
          int,
          FitEventVisual,
          FitPreviewVisual,
          FitExtraVisual,
          int,
          FitEventVisual,
          FitPreviewVisual,
          FitExtraVisual
        >
    implements IFitGamePresenter {
  FitGamePresenter({required super.cubit, required CoordKeyCodec<C> codec})
    : _codec = codec,
      super(
        decodeCell: codec.decode,
        projectionMapper: FitProjectionMapper<C>(
          codec,
          readActiveTime: () => cubit.activeTime,
        ),
        presentationMapper: const FitPresentationMapper(),
        previewResolver: (state, move, rejection) =>
            _resolvePreview(codec, state, move, rejection),
      );

  final CoordKeyCodec<C> _codec;

  @override
  Future<void> previewPlace({
    required int pieceId,
    required String anchorKey,
  }) => previewDomainMove(
    PlaceFitPiece<C>(PieceId(pieceId), _codec.decode(anchorKey)),
  );

  @override
  Future<void> previewMove({required int pieceId, required String anchorKey}) =>
      previewDomainMove(
        MoveFitPiece<C>(PieceId(pieceId), _codec.decode(anchorKey)),
      );

  @override
  void clearPreview() => clearDomainPreview();

  @override
  Future<void> placePiece({required int pieceId, required String anchorKey}) =>
      submitDomainMove(
        PlaceFitPiece<C>(PieceId(pieceId), _codec.decode(anchorKey)),
      );

  @override
  Future<void> movePiece({required int pieceId, required String anchorKey}) =>
      submitDomainMove(
        MoveFitPiece<C>(PieceId(pieceId), _codec.decode(anchorKey)),
      );

  @override
  Future<void> removePiece(int pieceId) =>
      submitDomainMove(RemoveFitPiece<C>(PieceId(pieceId)));

  @override
  Future<void> rotatePiece(int pieceId) async {
    final state = currentDomainState;
    if (state == null) return;
    await submitDomainMove(
      RotateFitPiece<C>(
        PieceId(pieceId),
        state.board.topology.basicRotations.first,
      ),
    );
  }

  @override
  Duration currentPlayedTime() {
    final state = currentDomainState;
    if (state == null) return Duration.zero;
    return state.playedTime(activeTime ?? Duration.zero);
  }

  static MovePreviewViewModel<FitPreviewVisual>?
  _resolvePreview<C extends Coord>(
    CoordKeyCodec<C> codec,
    FitState<C> state,
    FitMove<C> move,
    RejectionReason? rejection,
  ) {
    final (PieceId piece, C? anchor, bool expectInTray) = switch (move) {
      PlaceFitPiece(:final piece, :final anchor) => (piece, anchor, true),
      MoveFitPiece(:final piece, :final anchor) => (piece, anchor, false),
      RotateFitPiece() ||
      RemoveFitPiece() ||
      FitEye() ||
      FitHourglass() ||
      FitMelt() => (const PieceId(-1), null, false),
    };
    if (anchor == null) return null;
    if (state.tray.contains(piece) != expectInTray) return null;
    final board = state.board;
    final cells = [...?board.topology.place(state.shapes[piece.value], anchor)]
        .where(board.contains)
        .map(codec.encode)
        .toList();
    if (cells.isEmpty) return null;
    return MovePreviewViewModel<FitPreviewVisual>(
      move: FitPreviewVisual(cells: cells, pieceId: piece.value),
      rejection: rejection == null
          ? null
          : RejectionViewModel(rejection.toString()),
    );
  }
}
