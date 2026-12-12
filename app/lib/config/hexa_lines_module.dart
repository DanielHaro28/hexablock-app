import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/codecs/cell_json.dart';
import '../adapters/codecs/lines_state_codec.dart';
import '../adapters/mappers/lines_config_mapper.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/game/how_to_play.dart';
import '../frameworks/ui/hexa_lines/lines_event_sounds.dart';
import '../frameworks/ui/hexa_lines/lines_game_screen.dart';
import '../frameworks/ui/hexa_lines/lines_how_to_play.dart';
import 'game_wiring.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// Hexa Lines in the app: its configuration, its factory and its screen
/// (ARQ-02 §3.1). The use cases of the game, with its record (RN-HL-70,
/// 71), come from the app's [GameWiring].
final class HexaLinesModule implements VariantModule {
  /// The module, with the decoded `assets/config/hexa-lines.json`, whose
  /// games are wired by [_wiring].
  ///
  /// POD-03 supplies the economy's limit when the rescue dialog is ready.
  /// Until then a lost game can still reach its game-over screen.
  const HexaLinesModule(this._config, this._wiring, {this.maxPowers = 0});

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
  EventSounds get sounds => const LinesEventSounds();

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
    return BlocProvider(
      create: (_) =>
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
      child: LinesGameScreen<C>(
        layout: entry.layout,
        sounds: sounds,
        howToPlay: howToPlay,
      ),
    );
  }
}
