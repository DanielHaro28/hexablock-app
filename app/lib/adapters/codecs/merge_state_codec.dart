import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'cell_json.dart';
import 'saved_json.dart';

/// Writes and reads a saved game of Hexa Merge (D-156, ARQ-04 §8): its
/// tiles, the generator, the score and whether the target was reached
/// before (RN-HM-51), and its modifiers (RN-MOD-04): the largest tile
/// reached, the stones, the tiles asleep and the flower. The undo history
/// is written state by state with it. Version 2 added the modifiers; a game
/// of version 1 is discarded like any older one.
final class MergeStateCodec<C extends Coord>
    implements IGameStateCodec<MergeState<C>> {
  /// The codec over the cells of [_cells].
  const MergeStateCodec(this._cells);

  final CellJson<C> _cells;

  @override
  int get version => 2;

  @override
  Map<String, Object?> encode(MergeState<C> state) => {
    'board': _cells.writeBoard(state.board, (tile) => tile.value),
    'random': state.random.state,
    'seed': state.seed,
    'score': state.score,
    'targetAlreadyReached': state.targetAlreadyReached,
    'reachedTile': state.reachedTile,
    'stones': _cells.writeCells(state.stones),
    'asleep': [
      for (final MapEntry(key: cell, value: slides) in state.asleep.entries)
        {'cell': _cells.write(cell), 'slides': slides},
    ],
    'flower': switch (state.flower) {
      final flower? => _cells.write(flower),
      null => null,
    },
  };

  @override
  MergeState<C> decode(Map<String, Object?> json) => readSaved(
    () => MergeState<C>(
      board: _cells.readBoard(json['board'], (value) => Tile(readInt(value))),
      random: readRandom(json['random']),
      seed: readInt(json['seed']),
      score: readInt(json['score']),
      targetAlreadyReached: switch (json['targetAlreadyReached']) {
        final bool reached => reached,
        _ => invalidSavedGame(),
      },
      reachedTile: readInt(json['reachedTile']),
      stones: _cells.readCells(json['stones']).toSet(),
      asleep: Map.fromEntries(readList(json['asleep']).map(_asleepOf)),
      flower: switch (json['flower']) {
        null => null,
        final flower => _cells.read(flower),
      },
    ),
  );

  /// One tile asleep of [json]: its cell and the slides it still sleeps.
  MapEntry<C, int> _asleepOf(Object? json) => switch (json) {
    {'cell': final cell, 'slides': final slides} => MapEntry(
      _cells.read(cell),
      readInt(slides),
    ),
    _ => invalidSavedGame(),
  };
}
