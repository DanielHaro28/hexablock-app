import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../game/coord_key_codec.dart';
import '../game/game_presentation_adapter.dart';
import 'fit_presentation_models.dart';

/// Projects Hexa Fit domain models into engine-independent presentation data
/// using [CoordKeyCodec] (T-35).
final class FitProjectionMapper<C extends Coord>
    implements
        IVariantProjectionMapper<
          C,
          PieceId,
          FitMove<C>,
          FitState<C>,
          int,
          FitEventVisual,
          FitPreviewVisual,
          FitExtraVisual
        > {
  /// Reads the active time with [readActiveTime]; without it the time is
  /// not measured and the time star is not earned (T-39).
  FitProjectionMapper(this._codec, {Duration? Function()? readActiveTime})
    : _readActiveTime = readActiveTime ?? (() => null);

  final CoordKeyCodec<C> _codec;
  final Duration? Function() _readActiveTime;

  @override
  String coordKey(C coord) => _codec.encode(coord);

  @override
  int cellData(PieceId cell) => cell.value;

  @override
  FitExtraVisual extraOf(FitState<C> state) {
    final traySet = state.tray.toSet();
    // The attempt the progress keeps (T-39).
    final attempt = FitAttempt.of(state, activeTime: _readActiveTime());
    final stars = attempt.stars;
    return FitExtraVisual(
      eye: switch (state.eye?.verdict) {
        null => null,
        FitEyeVerdict.onTrack => FitEyeVisual.onTrack,
        FitEyeVerdict.stuck => FitEyeVisual.stuck,
        FitEyeVerdict.marks => FitEyeVisual.marks,
      },
      marked: [
        for (final piece in state.eye?.marked ?? <PieceId>{}) piece.value,
      ],
      levelOrder: state.level.order,
      moves: attempt.moves,
      playedTime: attempt.time,
      stars: FitStarsVisual(forMoves: stars.forMoves, forTime: stars.forTime),
      thresholdsMoves: state.level.thresholds.moves,
      thresholdsTime: state.level.thresholds.time,
      pieces: [
        for (var index = 0; index < state.pieces.length; index++)
          _pieceVisual(state, index, traySet),
      ],
      levelModifiers: {
        for (final piece in state.level.pieces)
          for (final modifier in piece.modifiers) _modifierVisual(modifier),
      },
    );
  }

  @override
  FitEventVisual? variantEventOf(GameEvent<C> event) => switch (event) {
    FitPiecePlaced(:final piece, :final cells) => FitPiecePlacedVisual(
      piece.value,
      [for (final cell in cells) _codec.encode(cell)],
    ),
    FitPieceMoved(:final piece, :final from, :final to) => FitPieceMovedVisual(
      piece.value,
      [for (final cell in from) _codec.encode(cell)],
      [for (final cell in to) _codec.encode(cell)],
    ),
    FitPieceRemoved(:final piece, :final cells) => FitPieceRemovedVisual(
      piece.value,
      [for (final cell in cells) _codec.encode(cell)],
    ),
    FitPieceRotated(:final piece) => FitPieceRotatedVisual(piece.value),
    FitPowerApplied(:final power) => FitPowerAppliedVisual(power.id),
    _ => null,
  };

  @override
  RejectionProjection rejectionOf(RejectionReason reason) =>
      RejectionProjection(reason.toString());

  @override
  FitPreviewVisual previewOf(FitMove<C> move) => switch (move) {
    PlaceFitPiece(:final piece, :final anchor) ||
    MoveFitPiece(
      :final piece,
      :final anchor,
    ) => FitPreviewVisual(cells: [_codec.encode(anchor)], pieceId: piece.value),
    RotateFitPiece(:final piece) || RemoveFitPiece(:final piece) =>
      FitPreviewVisual(cells: const [], pieceId: piece.value),
    FitEye() ||
    FitHourglass() ||
    FitMelt() => FitPreviewVisual(cells: const [], pieceId: -1),
  };

  FitPieceVisual _pieceVisual(
    FitState<C> state,
    int index,
    Set<PieceId> traySet,
  ) {
    final piece = state.pieces[index];
    final id = PieceId(index);
    final anchorCell = piece.isAnchored && index < state.level.pieces.length
        ? state.level.solution[piece.name]?.first
        : null;
    return FitPieceVisual(
      id: index,
      colorName: piece.color.name,
      cells: [
        for (final cell in state.board.topology.inReadingOrder(
          state.shapes[index].cells,
        ))
          _codec.encode(cell),
      ],
      canRotate: piece.canRotate,
      isAnchored: piece.isAnchored,
      isInTray: traySet.contains(id),
      isMelted: state.melted.contains(id),
      anchorMarkerCellKey: anchorCell == null
          ? null
          : _codec.encode(anchorCell),
    );
  }

  static FitModifierVisual _modifierVisual(FitModifier modifier) =>
      switch (modifier) {
        FitModifier.anchored => FitModifierVisual.anchored,
        FitModifier.spare => FitModifierVisual.spare,
        FitModifier.noRotate => FitModifierVisual.noRotate,
      };
}

/// Identity Layer 3 presentation mapper for Hexa Fit (T-35).
final class FitPresentationMapper
    implements
        IVariantPresentationMapper<
          int,
          FitEventVisual,
          FitPreviewVisual,
          FitExtraVisual,
          int,
          FitEventVisual,
          FitPreviewVisual,
          FitExtraVisual
        > {
  const FitPresentationMapper();

  @override
  int cellVisual(int data) => data;

  @override
  FitEventVisual eventVisual(FitEventVisual data) => data;

  @override
  FitPreviewVisual previewVisual(FitPreviewVisual data) => data;

  @override
  FitExtraVisual extraVisual(FitExtraVisual extra) => extra;
}
