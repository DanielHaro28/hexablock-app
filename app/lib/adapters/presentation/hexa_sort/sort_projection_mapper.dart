import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../game/coord_key_codec.dart';
import '../game/game_presentation_adapter.dart';
import 'sort_presentation_models.dart';

/// Projects Hexa Sort domain models into engine-independent presentation data
/// using [CoordKeyCodec] (T-35).
final class SortProjectionMapper<C extends Coord>
    implements
        IVariantProjectionMapper<
          C,
          ColorStack,
          SortMove<C>,
          SortState<C>,
          SortStackVisual,
          SortEventVisual,
          SortPreviewVisual,
          SortExtraVisual
        > {
  const SortProjectionMapper(this._codec);

  final CoordKeyCodec<C> _codec;

  @override
  String coordKey(C coord) => _codec.encode(coord);

  @override
  SortStackVisual cellData(ColorStack cell) => _stackVisual(cell);

  @override
  SortExtraVisual extraOf(SortState<C> state) => SortExtraVisual(
    moves: state.moves,
    goalsMet: state.goalsMet,
    goals: state.goals,
    tray: _stackVisual(state.tray),
    sampleCellKey: _codec.encode(state.board.cells.first),
    wasps: {
      for (final entry in state.wasps.entries)
        _codec.encode(entry.key): entry.value,
    },
    covered: {
      for (final entry in state.covered.entries)
        _codec.encode(entry.key): entry.value,
    },
    honeyCells: [
      for (final cell in state.level.honeyCells) _codec.encode(cell),
    ],
  );

  @override
  SortEventVisual? variantEventOf(GameEvent<C> event) => switch (event) {
    StackPlaced(:final cell, :final stack) => SortStackPlacedVisual(
      _codec.encode(cell),
      _stackVisual(stack),
    ),
    StackDiscarded() => const SortStackDiscardedVisual(),
    StackOffered(:final stack) => SortStackOfferedVisual(_stackVisual(stack)),
    StackTransferred(
      :final origin,
      :final destination,
      :final color,
      :final count,
    ) =>
      SortStackTransferredVisual(
        _codec.encode(origin),
        _codec.encode(destination),
        SortTileColorVisual(color.name),
        count,
      ),
    GoalCompleted(:final cell, :final color, :final count) =>
      SortGoalCompletedVisual(
        _codec.encode(cell),
        SortTileColorVisual(color.name),
        count,
      ),
    StackRemoved(:final cell) => SortStackRemovedVisual(_codec.encode(cell)),
    StacksSwapped(:final first, :final second) => SortStacksSwappedVisual(
      _codec.encode(first),
      _codec.encode(second),
    ),
    SortCountdownChanged(:final cell, :final kind, :final remaining) =>
      SortCountdownChangedVisual(
        _codec.encode(cell),
        _kindVisual(kind),
        remaining,
      ),
    _ => null,
  };

  @override
  RejectionProjection rejectionOf(RejectionReason reason) =>
      RejectionProjection(reason.toString());

  @override
  SortPreviewVisual previewOf(SortMove<C> move) => switch (move) {
    PlaceStack(:final cell) => SortPreviewVisual(_codec.encode(cell)),
    SortHammer(:final cell) => SortPreviewVisual(_codec.encode(cell)),
    SortSwap(:final first) => SortPreviewVisual(_codec.encode(first)),
    SortReroll() => const SortPreviewVisual(''),
  };

  static SortStackVisual _stackVisual(ColorStack stack) => SortStackVisual([
    for (final tile in stack.tiles) SortTileColorVisual(tile.name),
  ]);

  static SortCountdownKindVisual _kindVisual(SortCountdownKind kind) =>
      switch (kind) {
        SortCountdownKind.wasp => SortCountdownKindVisual.wasp,
        SortCountdownKind.coveredComb => SortCountdownKindVisual.coveredComb,
      };
}

/// Identity Layer 3 presentation mapper for Hexa Sort (T-35).
final class SortPresentationMapper
    implements
        IVariantPresentationMapper<
          SortStackVisual,
          SortEventVisual,
          SortPreviewVisual,
          SortExtraVisual,
          SortStackVisual,
          SortEventVisual,
          SortPreviewVisual,
          SortExtraVisual
        > {
  const SortPresentationMapper();

  @override
  SortStackVisual cellVisual(SortStackVisual data) => data;

  @override
  SortEventVisual eventVisual(SortEventVisual data) => data;

  @override
  SortPreviewVisual previewVisual(SortPreviewVisual data) => data;

  @override
  SortExtraVisual extraVisual(SortExtraVisual extra) => extra;
}
