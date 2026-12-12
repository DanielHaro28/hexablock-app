import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/codecs/cell_json.dart';
import '../adapters/codecs/merge_state_codec.dart';
import '../adapters/mappers/merge_config_mapper.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/game/how_to_play.dart';
import '../frameworks/ui/hexa_merge/merge_event_sounds.dart';
import '../frameworks/ui/hexa_merge/merge_game_screen.dart';
import '../frameworks/ui/hexa_merge/merge_how_to_play.dart';
import 'game_wiring.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// Hexa Merge in the app: its configuration, its factory and its screen
/// (ARQ-02 §3.1, EXTENSIBILITY.md). The use cases of the game, with its
/// record (RN-HM-70), come from the app's [GameWiring].
final class HexaMergeModule implements VariantModule {
  /// The module, with the decoded `assets/config/hexa-merge.json`, whose
  /// games are wired by [_wiring] and use up to [maxPowers] powers: the
  /// `powersPerGame` of the economy (RN-POD-10, RN-COM-04).
  const HexaMergeModule(this._config, this._wiring, {required this.maxPowers});

  /// The `gameId` of Hexa Merge in the contract.
  static const id = 'hexa-merge';

  /// The asset with the target, the chance of a 4 and the board per
  /// topology (D-132).
  static const configAsset = 'assets/config/hexa-merge.json';

  final Map<String, Object?> _config;
  final GameWiring _wiring;

  /// The most powers a game of Hexa Merge uses (RN-POD-10).
  final int maxPowers;

  @override
  String get gameId => id;

  @override
  EventSounds get sounds => const MergeEventSounds();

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
    return BlocProvider(
      create: (_) => _wiring.cubitFor<C, Tile, MergeMove<C>, MergeState<C>>(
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
        // Keep playing or a new game after the victory (RN-HM-51).
        offersNewGame: true,
        powerMoveOf: MergePowers.moveOf<C>,
        // POD-03 supplies the dialog that can use or decline a rescue: until
        // then a lost game ends as before (RN-POD-22).
        offersPowerRescue: false,
      )..start(),
      child: MergeGameScreen<C>(
        layout: entry.layout,
        sounds: sounds,
        howToPlay: howToPlay,
        modifiers: config.modifiers,
      ),
    );
  }
}
