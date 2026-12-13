import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../game/coord_key_codec.dart';
import '../game/game_presentation_adapter.dart';
import 'merge_presentation_models.dart';

/// Projects Hexa Merge domain models into engine-independent presentation data
/// using [CoordKeyCodec] (T-35).
final class MergeProjectionMapper<C extends Coord>
    implements
        IVariantProjectionMapper<
          C,
          Tile,
          MergeMove<C>,
          MergeState<C>,
          MergeTileVisual,
          MergeEventVisual,
          MergePreviewVisual,
          MergeExtraVisual
        > {
  const MergeProjectionMapper(this._codec);

  final CoordKeyCodec<C> _codec;

  @override
  String coordKey(C coord) => _codec.encode(coord);

  @override
  MergeTileVisual cellData(Tile cell) => MergeTileVisual(cell.value);

  @override
  MergeExtraVisual extraOf(MergeState<C> state) {
    final cells = state.board.cells.toList();
    final samples = <MergeDirectionSample>[];
    if (cells.isNotEmpty) {
      final center = cells[cells.length ~/ 2];
      final fromKey = _codec.encode(center);
      for (final direction in state.board.topology.directions) {
        samples.add(
          MergeDirectionSample(
            id: direction.id,
            fromKey: fromKey,
            toKey: _codec.encode(state.board.topology.step(center, direction)),
          ),
        );
      }
    }
    return MergeExtraVisual(
      highestTile: state.highestTile,
      stones: [for (final cell in state.stones) _codec.encode(cell)],
      asleep: {
        for (final entry in state.asleep.entries)
          _codec.encode(entry.key): entry.value,
      },
      flower: switch (state.flower) {
        final cell? => _codec.encode(cell),
        null => null,
      },
      directions: samples,
    );
  }

  @override
  MergeEventVisual? variantEventOf(GameEvent<C> event) => switch (event) {
    TilesSlid(:final direction, :final moves) => MergeTilesSlidVisual(
      direction.id,
      {
        for (final entry in moves.entries)
          _codec.encode(entry.key): _codec.encode(entry.value),
      },
    ),
    TilesMerged(:final cell, :final tile) => MergeTilesMergedVisual(
      _codec.encode(cell),
      MergeTileVisual(tile.value),
    ),
    TileSpawned(:final cell, :final tile) => MergeTileSpawnedVisual(
      _codec.encode(cell),
      MergeTileVisual(tile.value),
    ),
    StonePlaced(:final cell) => MergeStonePlacedVisual(_codec.encode(cell)),
    TileFellAsleep(:final cell, :final slides) => MergeTileFellAsleepVisual(
      _codec.encode(cell),
      slides,
    ),
    TileWokeUp(:final cell) => MergeTileWokeUpVisual(_codec.encode(cell)),
    FlowerPlaced(:final cell) => MergeFlowerPlacedVisual(_codec.encode(cell)),
    FlowerUsed(:final cell) => MergeFlowerUsedVisual(_codec.encode(cell)),
    CellHammered(:final cell) => MergeCellHammeredVisual(_codec.encode(cell)),
    TilesSwapped(:final first, :final second) => MergeTilesSwappedVisual(
      _codec.encode(first),
      _codec.encode(second),
    ),
    TilesSwept(:final cells) => MergeTilesSweptVisual([
      for (final cell in cells) _codec.encode(cell),
    ]),
    _ => null,
  };

  @override
  RejectionProjection rejectionOf(RejectionReason reason) =>
      RejectionProjection(reason.toString());

  @override
  MergePreviewVisual previewOf(MergeMove<C> move) => switch (move) {
    Slide(:final direction) => MergePreviewVisual(direction.id),
    MergeHammerMove(:final cell) => MergePreviewVisual(_codec.encode(cell)),
    MergeSwapMove(:final first) => MergePreviewVisual(_codec.encode(first)),
    MergeBroomMove() => const MergePreviewVisual('broom'),
  };
}

/// Identity Layer 3 presentation mapper for Hexa Merge (T-35).
final class MergePresentationMapper
    implements
        IVariantPresentationMapper<
          MergeTileVisual,
          MergeEventVisual,
          MergePreviewVisual,
          MergeExtraVisual,
          MergeTileVisual,
          MergeEventVisual,
          MergePreviewVisual,
          MergeExtraVisual
        > {
  const MergePresentationMapper();

  @override
  MergeTileVisual cellVisual(MergeTileVisual data) => data;

  @override
  MergeEventVisual eventVisual(MergeEventVisual data) => data;

  @override
  MergePreviewVisual previewVisual(MergePreviewVisual data) => data;

  @override
  MergeExtraVisual extraVisual(MergeExtraVisual extra) => extra;
}
