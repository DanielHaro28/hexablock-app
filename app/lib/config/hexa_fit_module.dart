import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/codecs/cell_json.dart';
import '../adapters/codecs/fit_state_codec.dart';
import '../adapters/mappers/fit_level_mapper.dart';
import '../adapters/mappers/level_family.dart';
import '../adapters/presentation/game/game_cubit.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/game/how_to_play.dart';
import '../frameworks/ui/hexa_fit/fit_event_sounds.dart';
import '../frameworks/ui/hexa_fit/fit_game_screen.dart';
import '../frameworks/ui/hexa_fit/fit_how_to_play.dart';
import 'fit_level_validator.dart';
import 'game_wiring.dart';
import 'level_catalog_start_game.dart';
import 'registries.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// Hexa Fit in the app: its levels, its factory, its use cases and its
/// screen (ARQ-02 §3.1). It has no configuration file: each level gives its
/// figure, its pieces and its thresholds (RN-HF-11).
///
/// Like Hexa Sort, each game builds the factory from the levels the
/// repository has when it starts (D-188), and a won level is kept as
/// completed with its attempt (RN-COM-73), compared by the best attempt of
/// Hexa Fit (RN-HF-71), the same rule the download of the progress
/// consolidates with (D-213). Its games measure their time with the clock of
/// the app, and an attempt keeps its stars, its time and its moves
/// (RN-HF-52, 62).
final class HexaFitModule implements LevelVariantModule {
  /// The module over the levels of [_levels], whose games are wired by
  /// [_wiring], with the cell shapes of [_topologies], with which its
  /// downloaded levels are checked.
  ///
  /// [maxPowers] is the limit of powers a game of the economy's
  /// configuration (RN-POD-10), and [hourglassDuration] the time the
  /// Hourglass stops, read from `assets/config/hexa-fit.json` (RN-HF-92,
  /// RN-COM-04).
  const HexaFitModule(
    this._levels,
    this._wiring,
    this._topologies, {
    required this.maxPowers,
    required this.hourglassDuration,
  });

  /// The `gameId` of Hexa Fit in the contract.
  static const id = 'hexa-fit';

  /// Where the values of Hexa Fit are (RN-COM-04).
  static const configAsset = 'assets/config/hexa-fit.json';

  /// The limit of powers in one game (RN-POD-10).
  final int maxPowers;

  /// The time the Hourglass stops (RN-HF-92).
  final Duration hourglassDuration;

  /// The time of an attempt without one: longer than any game.
  static const _noTime = 1 << 52;

  /// The best attempt of a level (RN-HF-71) over the attempts the app keeps.
  /// Every attempt of Hexa Fit has its stars and its time (RN-HF-62); the
  /// fields are optional only for variants without them, and one that lacks
  /// them compares as the worst, never as the best.
  static final _bestAttempt = fitBestAttempt<LevelAttempt>(
    stars: (attempt) => attempt.stars ?? 0,
    timeMs: (attempt) => attempt.timeMs ?? _noTime,
    moves: (attempt) => attempt.moves,
  );

  final ILevelRepository _levels;
  final GameWiring _wiring;
  final TopologyRegistry _topologies;

  /// The levels of Hexa Fit: `fit-<topology>-<nnn>`, each for one cell
  /// shape, because its figure is drawn in cells (RN-COM-75).
  static const levels = LevelFamily('fit', anyTopology: false);

  @override
  LevelFamily get levelFamily => levels;

  @override
  IProgressModel<LevelAttempt> get bestAttempt => _bestAttempt;

  @override
  ILevelValidator get levelValidator => FitLevelValidator(_topologies);

  @override
  String get gameId => id;

  @override
  EventSounds get sounds => const FitEventSounds();

  @override
  HowToPlay get howToPlay => fitHowToPlay;

  @override
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options) {
    final key = GameKey(gameId, entry.topology.id);
    return BlocProvider(
      create: (_) {
        // The Hourglass takes the active time of the game when it is used
        // (RN-HF-92), which only the cubit can read.
        late final GameCubit<C, PieceId, FitMove<C>, FitState<C>> cubit;
        cubit = _wiring.cubitFor<C, PieceId, FitMove<C>, FitState<C>>(
          (savedGames, owner) => LevelCatalogStartGame(
            _levels,
            savedGames,
            owner,
            (levels) => HexaFitFactory<C>(
              {
                for (final level in levels)
                  level.id: const FitLevelMapper().fromDefinition(
                    level,
                    entry.topology,
                    entry.coordOf,
                  ),
              },
              _wiring.clock,
              maxPowers: maxPowers,
              hourglassDuration: hourglassDuration,
            ),
          ),
          key,
          options,
          codec: FitStateCodec<C>(
            CellJson(entry.topology, entry.coordOf, entry.cellOf),
          ),
          keepsRecord: false,
          powerMoveOf: (power, target) => fitPowerMoveOf<C>(
            power,
            target,
            activeTime: () => cubit.activeTime,
          ),
          // POD-03 supplies the bar; Hexa Fit has no rescue (RN-POD-23).
          offersPowerRescue: false,
          levelResultOf: (won, activeTime) {
            // Every game of Hexa Fit measures its time (RN-HF-52):
            // without it, no star of the time can be given. The time
            // the Hourglass stopped does not count (RN-HF-92).
            final time = won.playedTime(
              activeTime ?? (throw StateError('Hexa Fit has no timer')),
            );
            return LevelCompletedResult(
              key,
              levelId: won.levelId,
              moves: won.moves,
              stars: FitStars.of(
                won.level.thresholds,
                moves: won.moves,
                time: time,
              ).count,
              timeMs: time.inMilliseconds,
              model: _bestAttempt,
            );
          },
        )..start();
        return cubit;
      },
      child: FitGameScreen<C>(
        layout: entry.layout,
        sounds: sounds,
        howToPlay: howToPlay,
      ),
    );
  }
}
