import 'package:flutter/widgets.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/codecs/cell_json.dart';
import '../adapters/codecs/sort_state_codec.dart';
import '../adapters/mappers/board_config_mapper.dart';
import '../adapters/mappers/level_family.dart';
import '../adapters/mappers/sort_level_mapper.dart';
import '../adapters/mappers/sort_scoring_mapper.dart';
import '../adapters/presentation/game/coord_key_codec.dart';
import '../adapters/presentation/hexa_sort/sort_game_presenter.dart';
import '../adapters/presentation/hexa_sort/sort_presentation_models.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/game/how_to_play.dart';
import '../frameworks/ui/hexa_sort/sort_event_sounds.dart';
import '../frameworks/ui/hexa_sort/sort_game_screen.dart';
import '../frameworks/ui/hexa_sort/sort_how_to_play.dart';
import '../frameworks/ui/topologies/keyed_topology_layout.dart';
import 'game_wiring.dart';
import 'owned_presenter_scope.dart';
import 'registries.dart';
import 'sort_level_validator.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// Hexa Sort in the app: its default board, its scoring values, its
/// levels, its factory, its use cases and its screen (ARQ-02 §3.1).
final class HexaSortModule implements LevelVariantModule {
  const HexaSortModule(
    this._config,
    this._levels,
    this._wiring,
    this._topologies, {
    required this.maxPowers,
    this._onCatalogLoaded,
  });

  static const id = 'hexa-sort';
  static const configAsset = 'assets/config/hexa-sort.json';

  static final _bestAttempt = sortBestAttempt<LevelAttempt>(
    moves: (attempt) => attempt.moves,
    score: (attempt) => attempt.score ?? 0,
  );

  final Map<String, Object?> _config;
  final ILevelRepository _levels;
  final GameWiring _wiring;
  final TopologyRegistry _topologies;
  final int maxPowers;
  final void Function(GameKey game, List<LevelDefinition>? catalog)?
  _onCatalogLoaded;

  /// The levels of Hexa Sort: `sort-<topology>-<nnn>`, also for `any`
  /// cell shape when they have no stacks to start with (RN-COM-75).
  static const family = LevelFamily('sort', anyTopology: true);

  @override
  LevelFamily get levelFamily => family;

  @override
  IProgressModel<LevelAttempt> get bestAttempt => _bestAttempt;

  @override
  ILevelValidator get levelValidator =>
      SortLevelValidator(_config, _topologies);

  @override
  String get gameId => id;

  @override
  EventSounds<SortEventVisual> get sounds => const SortEventSounds();

  @override
  HowToPlay get howToPlay => sortHowToPlay;

  @override
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options) {
    final board = const BoardConfigMapper().boardOf(_config, entry.topology.id);
    final scoring = const SortScoringMapper().scoringOf(_config);
    final game = GameKey(gameId, entry.topology.id);
    final coordCodec = CoordKeyCodec<C>(entry.coordOf, entry.cellOf);
    final keyedLayout = KeyedTopologyLayout<C>(entry.layout, coordCodec);
    return OwnedPresenterScope<
      C,
      ColorStack,
      SortMove<C>,
      SortState<C>,
      ISortGamePresenter
    >(
      createCubit: () =>
          _wiring.cubitFor<C, ColorStack, SortMove<C>, SortState<C>>(
            (savedGames, owner, session) => StartGameUseCase.forLevels(
              (levels) => HexaSortFactory<C>(
                {
                  for (final level in levels)
                    level.id: const SortLevelMapper().fromDefinition(
                      level,
                      entry.topology,
                      board,
                      entry.coordOf,
                    ),
                },
                scoring,
                maxPowers: maxPowers,
              ),
              _levels,
              savedGames,
              owner,
              session,
              onCatalogLoaded: _onCatalogLoaded,
            ),
            game,
            options,
            codec: SortStateCodec<C>(
              CellJson(entry.topology, entry.coordOf, entry.cellOf),
            ),
            keepsRecord: false,
            powerMoveOf: sortPowerMoveOf<C>,
            levelResultOf: (won, _) => LevelCompletedResult(
              game,
              levelId: won.levelId,
              moves: won.moves,
              score: won.score,
              model: _bestAttempt,
            ),
          )..start(),
      createPresenter: (cubit) =>
          SortGamePresenter<C>(cubit: cubit, codec: coordCodec),
      builder: (context, presenter) => SortGameScreen(
        presenter: presenter,
        layout: keyedLayout,
        sounds: sounds,
        howToPlay: howToPlay,
      ),
    );
  }
}
