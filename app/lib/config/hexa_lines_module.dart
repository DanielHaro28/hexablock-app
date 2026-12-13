import 'package:flutter/widgets.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/codecs/cell_json.dart';
import '../adapters/codecs/lines_state_codec.dart';
import '../adapters/mappers/lines_config_mapper.dart';
import '../adapters/presentation/game/coord_key_codec.dart';
import '../adapters/presentation/hexa_lines/lines_game_presenter.dart';
import '../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/game/how_to_play.dart';
import '../frameworks/ui/hexa_lines/lines_event_sounds.dart';
import '../frameworks/ui/hexa_lines/lines_game_screen.dart';
import '../frameworks/ui/hexa_lines/lines_how_to_play.dart';
import '../frameworks/ui/topologies/keyed_topology_layout.dart';
import 'game_wiring.dart';
import 'owned_presenter_scope.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// Hexa Lines in the app: its configuration, its factory and its screen
/// (ARQ-02 §3.1).
final class HexaLinesModule implements VariantModule {
  /// The module, with the decoded `assets/config/hexa-lines.json`, whose
  /// games are wired by [_wiring].
  const HexaLinesModule(this._config, this._wiring, {required this.maxPowers});

  /// The `gameId` of Hexa Lines in the contract.
  static const id = 'hexa-lines';

  /// The asset with the board and the catalog per topology (D-132).
  static const configAsset = 'assets/config/hexa-lines.json';

  final Map<String, Object?> _config;
  final GameWiring _wiring;

  /// The configured limit for all powers in one game.
  final int maxPowers;

  @override
  String get gameId => id;

  @override
  EventSounds<LinesEventVisual> get sounds => const LinesEventSounds();

  @override
  HowToPlay get howToPlay => linesHowToPlay;

  @override
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options) {
    final config = const LinesConfigMapper().fromJson(
      _config,
      entry.topology.id,
      entry.coordOf,
    );
    final game = GameKey(gameId, entry.topology.id);
    final coordCodec = CoordKeyCodec<C>(entry.coordOf, entry.cellOf);
    final keyedLayout = KeyedTopologyLayout<C>(entry.layout, coordCodec);
    return OwnedPresenterScope<
      C,
      PieceColor,
      LinesMove<C>,
      LinesState<C>,
      ILinesGamePresenter
    >(
      createCubit: () =>
          _wiring.cubitFor<C, PieceColor, LinesMove<C>, LinesState<C>>(
            (savedGames, owner, session) => StartGameUseCase(
              HexaLinesFactory<C>(entry.topology, config, maxPowers: maxPowers),
              savedGames,
              owner,
              session,
            ),
            game,
            options,
            codec: LinesStateCodec<C>(
              CellJson(entry.topology, entry.coordOf, entry.cellOf),
            ),
            keepsRecord: true,
            powerMoveOf: linesPowerMoveOf<C>,
          )..start(),
      createPresenter: (cubit) =>
          LinesGamePresenter<C>(cubit: cubit, codec: coordCodec),
      builder: (context, presenter) => LinesGameScreen(
        presenter: presenter,
        layout: keyedLayout,
        sounds: sounds,
        howToPlay: howToPlay,
      ),
    );
  }
}
