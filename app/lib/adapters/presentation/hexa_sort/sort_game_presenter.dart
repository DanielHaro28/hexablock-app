import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../game/coord_key_codec.dart';
import '../game/game_presenter.dart';
import '../game/projected_game_presenter.dart';
import 'sort_presentation_models.dart';
import 'sort_projection_mapper.dart';

/// Engine-independent presenter contract for the Hexa Sort screen (T-35).
abstract interface class ISortGamePresenter
    implements
        IGamePresenter<
          SortStackVisual,
          SortPreviewVisual,
          SortEventVisual,
          SortExtraVisual
        > {
  /// Submits placing the tray stack on [coordKey].
  Future<void> placeStack(String coordKey);
}

/// Layer 3 presenter for Hexa Sort translating opaque `coordKey` taps into
/// [PlaceStack] moves (T-35).
final class SortGamePresenter<C extends Coord>
    extends
        ProjectedGamePresenter<
          C,
          ColorStack,
          SortMove<C>,
          SortState<C>,
          SortStackVisual,
          SortEventVisual,
          SortPreviewVisual,
          SortExtraVisual,
          SortStackVisual,
          SortEventVisual,
          SortPreviewVisual,
          SortExtraVisual
        >
    implements ISortGamePresenter {
  SortGamePresenter({required super.cubit, required CoordKeyCodec<C> codec})
    : _codec = codec,
      super(
        decodeCell: codec.decode,
        projectionMapper: SortProjectionMapper<C>(codec),
        presentationMapper: const SortPresentationMapper(),
      );

  final CoordKeyCodec<C> _codec;

  @override
  Future<void> placeStack(String coordKey) =>
      submitDomainMove(PlaceStack<C>(_codec.decode(coordKey)));
}
