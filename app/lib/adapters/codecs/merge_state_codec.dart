import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'cell_json.dart';
import 'saved_json.dart';

/// Writes and reads a saved game of Hexa Merge (D-156, ARQ-04 §8): its
/// tiles, the generator, the score and whether the target was reached
/// before (RN-HM-51). The undo history is written state by state with it.
final class MergeStateCodec<C extends Coord>
    implements IGameStateCodec<MergeState<C>> {
  /// The codec over the cells of [_cells].
  const MergeStateCodec(this._cells);

  final CellJson<C> _cells;

  @override
  int get version => 1;

  @override
  Map<String, Object?> encode(MergeState<C> state) => {
    'board': _cells.writeBoard(state.board, (tile) => tile.value),
    'random': state.random.state,
    'seed': state.seed,
    'score': state.score,
    'targetAlreadyReached': state.targetAlreadyReached,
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
    ),
  );
}
