import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../game/coord_key_codec.dart';
import '../game/game_presentation_adapter.dart';
import 'lines_presentation_models.dart';

/// Projects Hexa Lines domain models into engine-independent presentation data
/// using [CoordKeyCodec] (T-35).
final class LinesProjectionMapper<C extends Coord>
    implements
        IVariantProjectionMapper<
          C,
          PieceColor,
          LinesMove<C>,
          LinesState<C>,
          LinesColorVisual,
          LinesEventVisual,
          LinesPreviewVisual,
          LinesExtraVisual
        > {
  LinesProjectionMapper(this._codec);

  final CoordKeyCodec<C> _codec;
  GridTopology<C>? _topology;

  @override
  String coordKey(C coord) => _codec.encode(coord);

  @override
  LinesColorVisual cellData(PieceColor cell) => LinesColorVisual(cell.name);

  @override
  LinesExtraVisual extraOf(LinesState<C> state) {
    final topology = _topology = state.board.topology;
    return LinesExtraVisual(
      tray: [
        for (final piece in state.tray)
          piece == null ? null : _pieceVisual(piece, topology),
      ],
      flowers: [for (final cell in state.flowers) _codec.encode(cell)],
      wax: [for (final cell in state.wax) _codec.encode(cell)],
      ice: [for (final cell in state.ice) _codec.encode(cell)],
    );
  }

  @override
  LinesEventVisual? variantEventOf(GameEvent<C> event) => switch (event) {
    PiecePlaced(:final trayIndex, :final cells) => LinesPiecePlacedVisual(
      trayIndex,
      [for (final cell in cells) _codec.encode(cell)],
    ),
    LinesCleared(:final lines, :final clearedCells, :final streak) =>
      LinesLinesClearedVisual(
        [
          for (final line in lines)
            [for (final cell in line) _codec.encode(cell)],
        ],
        [for (final cell in clearedCells) _codec.encode(cell)],
        streak: streak,
      ),
    TrayRefilled(:final pieces) => LinesTrayRefilledVisual([
      for (final piece in pieces) _pieceVisual(piece, _topology),
    ]),
    LinesPowerApplied(:final power, :final clearedCells) =>
      LinesPowerAppliedVisual(power.id, [
        for (final cell in clearedCells) _codec.encode(cell),
      ]),
    LinesModifierChanged(:final modifier, :final cell, :final appeared) =>
      LinesModifierChangedVisual(
        _modifierVisual(modifier),
        _codec.encode(cell),
        appeared: appeared,
      ),
    _ => null,
  };

  @override
  RejectionProjection rejectionOf(RejectionReason reason) =>
      RejectionProjection(reason.toString());

  @override
  LinesPreviewVisual previewOf(LinesMove<C> move) => switch (move) {
    PlacePiece(:final anchor) => LinesPreviewVisual(
      cells: [_codec.encode(anchor)],
      color: const LinesColorVisual(''),
    ),
    LinesBomb(:final cell) => LinesPreviewVisual(
      cells: [_codec.encode(cell)],
      color: const LinesColorVisual(''),
    ),
    LinesNewTray() || LinesDrop() => LinesPreviewVisual(
      cells: const [],
      color: const LinesColorVisual(''),
    ),
  };

  LinesPieceVisual _pieceVisual(
    LinesPiece<C> piece,
    GridTopology<C>? topology,
  ) {
    final ordered =
        topology?.inReadingOrder(piece.shape.cells) ?? piece.shape.cells;
    return LinesPieceVisual(
      cells: [for (final cell in ordered) _codec.encode(cell)],
      color: cellData(piece.color),
    );
  }

  LinesModifierVisual _modifierVisual(LinesModifier modifier) =>
      switch (modifier) {
        LinesModifier.flower => LinesModifierVisual.flower,
        LinesModifier.wax => LinesModifierVisual.wax,
        LinesModifier.ice => LinesModifierVisual.ice,
      };
}

/// Identity Layer 3 presentation mapper for Hexa Lines (T-35).
final class LinesPresentationMapper
    implements
        IVariantPresentationMapper<
          LinesColorVisual,
          LinesEventVisual,
          LinesPreviewVisual,
          LinesExtraVisual,
          LinesColorVisual,
          LinesEventVisual,
          LinesPreviewVisual,
          LinesExtraVisual
        > {
  const LinesPresentationMapper();

  @override
  LinesColorVisual cellVisual(LinesColorVisual data) => data;

  @override
  LinesEventVisual eventVisual(LinesEventVisual data) => data;

  @override
  LinesPreviewVisual previewVisual(LinesPreviewVisual data) => data;

  @override
  LinesExtraVisual extraVisual(LinesExtraVisual extra) => extra;
}
