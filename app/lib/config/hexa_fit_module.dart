import 'package:flutter/widgets.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/codecs/cell_json.dart';
import '../adapters/codecs/fit_state_codec.dart';
import '../adapters/mappers/fit_level_mapper.dart';
import '../adapters/mappers/level_family.dart';
import '../adapters/presentation/game/coord_key_codec.dart';
import '../adapters/presentation/game/game_cubit.dart';
import '../adapters/presentation/hexa_fit/fit_game_presenter.dart';
import '../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/game/how_to_play.dart';
import '../frameworks/ui/hexa_fit/fit_event_sounds.dart';
import '../frameworks/ui/hexa_fit/fit_game_screen.dart';
import '../frameworks/ui/hexa_fit/fit_how_to_play.dart';
import '../frameworks/ui/topologies/keyed_topology_layout.dart';
import 'fit_level_validator.dart';
import 'game_wiring.dart';
import 'owned_presenter_scope.dart';
import 'registries.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// Hexa Fit in the app: its levels, its factory, its use cases and its
/// screen (ARQ-02 §3.1).
final class HexaFitModule implements LevelVariantModule {
  const HexaFitModule(
    this._levels,
    this._wiring,
    this._topologies, {
    required this.maxPowers,
    required this.hourglassDuration,
    this._onCatalogLoaded,
  });

  static const id = 'hexa-fit';
  static const configAsset = 'assets/config/hexa-fit.json';

  final int maxPowers;
  final Duration hourglassDuration;
  static const _noTime = 1 << 52;

  static final _bestAttempt = fitBestAttempt<LevelAttempt>(
    stars: (attempt) => attempt.stars ?? 0,
    timeMs: (attempt) => attempt.timeMs ?? _noTime,
    moves: (attempt) => attempt.moves,
  );

  final ILevelRepository _levels;
  final GameWiring _wiring;
  final TopologyRegistry _topologies;
  final void Function(GameKey game, List<LevelDefinition>? catalog)?
  _onCatalogLoaded;

  /// The levels of Hexa Fit: `fit-<topology>-<nnn>`, each for one cell
  /// shape, because its figure is drawn in cells (RN-COM-75).
  static const family = LevelFamily('fit', anyTopology: false);

  @override
  LevelFamily get levelFamily => family;

  @override
  IProgressModel<LevelAttempt> get bestAttempt => _bestAttempt;

  @override
  ILevelValidator get levelValidator => FitLevelValidator(_topologies);

  @override
  String get gameId => id;

  @override
  EventSounds<FitEventVisual> get sounds => const FitEventSounds();

  @override
  HowToPlay get howToPlay => fitHowToPlay;

  @override
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options) {
    final key = GameKey(gameId, entry.topology.id);
    final coordCodec = CoordKeyCodec<C>(entry.coordOf, entry.cellOf);
    final keyedLayout = KeyedTopologyLayout<C>(entry.layout, coordCodec);
    return OwnedPresenterScope<
      C,
      PieceId,
      FitMove<C>,
      FitState<C>,
      IFitGamePresenter
    >(
      createCubit: () {
        late final GameCubit<C, PieceId, FitMove<C>, FitState<C>> cubit;
        cubit = _wiring.cubitFor<C, PieceId, FitMove<C>, FitState<C>>(
          (savedGames, owner, session) => StartGameUseCase.forLevels(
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
            _levels,
            savedGames,
            owner,
            session,
            onCatalogLoaded: _onCatalogLoaded,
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
          offersPowerRescue: false,
          levelResultOf: (won, activeTime) {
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
      createPresenter: (cubit) =>
          FitGamePresenter<C>(cubit: cubit, codec: coordCodec),
      builder: (context, presenter) => FitGameScreen(
        presenter: presenter,
        layout: keyedLayout,
        sounds: sounds,
        howToPlay: howToPlay,
      ),
    );
  }
}
