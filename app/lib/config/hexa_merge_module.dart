import 'package:flutter/widgets.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/codecs/cell_json.dart';
import '../adapters/codecs/merge_state_codec.dart';
import '../adapters/mappers/merge_config_mapper.dart';
import '../adapters/presentation/game/coord_key_codec.dart';
import '../adapters/presentation/hexa_merge/merge_game_presenter.dart';
import '../adapters/presentation/hexa_merge/merge_presentation_models.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/game/how_to_play.dart';
import '../frameworks/ui/hexa_merge/merge_event_sounds.dart';
import '../frameworks/ui/hexa_merge/merge_game_screen.dart';
import '../frameworks/ui/hexa_merge/merge_how_to_play.dart';
import '../frameworks/ui/topologies/keyed_topology_layout.dart';
import 'game_wiring.dart';
import 'owned_presenter_scope.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// Hexa Merge in the app: its configuration, its factory and its screen
/// (ARQ-02 §3.1, EXTENSIBILITY.md).
final class HexaMergeModule implements VariantModule {
  const HexaMergeModule(this._config, this._wiring, {required this.maxPowers});

  static const id = 'hexa-merge';
  static const configAsset = 'assets/config/hexa-merge.json';

  final Map<String, Object?> _config;
  final GameWiring _wiring;
  final int maxPowers;

  @override
  String get gameId => id;

  @override
  EventSounds<MergeEventVisual> get sounds => const MergeEventSounds();

  @override
  HowToPlay get howToPlay =>
      mergeHowToPlay(target: const MergeConfigMapper().targetOf(_config));

  @override
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options) {
    final config = const MergeConfigMapper().fromJson(
      _config,
      entry.topology.id,
    );
    final game = GameKey(gameId, entry.topology.id);
    final coordCodec = CoordKeyCodec<C>(entry.coordOf, entry.cellOf);
    final keyedLayout = KeyedTopologyLayout<C>(entry.layout, coordCodec);
    return OwnedPresenterScope<
      C,
      Tile,
      MergeMove<C>,
      MergeState<C>,
      IMergeGamePresenter
    >(
      createCubit: () => _wiring.cubitFor<C, Tile, MergeMove<C>, MergeState<C>>(
        (savedGames, owner, session) => StartGameUseCase(
          HexaMergeFactory<C>(entry.topology, config, maxPowers: maxPowers),
          savedGames,
          owner,
          session,
        ),
        game,
        options,
        codec: MergeStateCodec<C>(
          CellJson(entry.topology, entry.coordOf, entry.cellOf),
        ),
        keepsRecord: true,
        offersNewGame: true,
        powerMoveOf: MergePowers.moveOf<C>,
        offersPowerRescue: false,
      )..start(),
      createPresenter: (cubit) =>
          MergeGamePresenter<C>(cubit: cubit, codec: coordCodec),
      builder: (context, presenter) => MergeGameScreen(
        presenter: presenter,
        layout: keyedLayout,
        sounds: sounds,
        howToPlay: howToPlay,
        flowerMultiplier: config.modifiers?.flowerMultiplier,
      ),
    );
  }
}
