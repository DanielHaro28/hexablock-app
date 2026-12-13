import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../game/coord_key_codec.dart';
import '../game/game_presentation_models.dart';
import '../game/game_presenter.dart';
import '../game/projected_game_presenter.dart';
import 'merge_presentation_models.dart';
import 'merge_projection_mapper.dart';

/// Engine-independent presenter contract for the Hexa Merge screen (T-35).
abstract interface class IMergeGamePresenter
    implements
        IGamePresenter<
          MergeTileVisual,
          MergePreviewVisual,
          MergeEventVisual,
          MergeExtraVisual
        > {
  /// Reports the result of this swipe so only a rejection triggers a nudge.
  Future<MoveDisposition> slide(String directionId);
}

/// Layer 3 presenter for Hexa Merge translating opaque direction IDs into
/// [Slide] moves (T-35).
final class MergeGamePresenter<C extends Coord>
    extends
        ProjectedGamePresenter<
          C,
          Tile,
          MergeMove<C>,
          MergeState<C>,
          MergeTileVisual,
          MergeEventVisual,
          MergePreviewVisual,
          MergeExtraVisual,
          MergeTileVisual,
          MergeEventVisual,
          MergePreviewVisual,
          MergeExtraVisual
        >
    implements IMergeGamePresenter {
  MergeGamePresenter({required super.cubit, required CoordKeyCodec<C> codec})
    : super(
        decodeCell: codec.decode,
        projectionMapper: MergeProjectionMapper<C>(codec),
        presentationMapper: const MergePresentationMapper(),
      );

  @override
  Future<MoveDisposition> slide(String directionId) async {
    final state = currentDomainState;
    if (state == null) return MoveDisposition.ignored;
    final direction = state.board.topology.directions
        .where((d) => d.id == directionId)
        .firstOrNull;
    if (direction == null) return MoveDisposition.ignored;
    return cubit.submitWithResult(Slide(direction));
  }
}
