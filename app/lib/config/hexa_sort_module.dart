import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/codecs/cell_json.dart';
import '../adapters/codecs/sort_state_codec.dart';
import '../adapters/mappers/board_config_mapper.dart';
import '../adapters/mappers/level_family.dart';
import '../adapters/mappers/sort_level_mapper.dart';
import '../adapters/mappers/sort_scoring_mapper.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/game/how_to_play.dart';
import '../frameworks/ui/hexa_sort/sort_event_sounds.dart';
import '../frameworks/ui/hexa_sort/sort_game_screen.dart';
import '../frameworks/ui/hexa_sort/sort_how_to_play.dart';
import 'game_wiring.dart';
import 'level_catalog_start_game.dart';
import 'registries.dart';
import 'sort_level_validator.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// Hexa Sort in the app: its default board, its scoring values, its
/// levels, its factory, its use cases and its screen (ARQ-02 §3.1).
///
/// Each game builds the factory from the levels the repository has when it
/// starts (D-188), each read by [SortLevelMapper] on the cell shape of the
/// game, so the factory and the level selection never see different levels.
/// The other use cases of the game come from the app's [GameWiring], without
/// a record: the screen of Hexa Sort shows none (DIS-09). A won level is
/// kept as completed with its attempt, compared by the best attempt of
/// Hexa Sort (RN-HS-70, 71, D-230), the same rule the download of the
/// progress consolidates with; and a downloaded level is checked by its
/// [SortLevelValidator] (D-205). Both are registered from this module
/// (D-232).
final class HexaSortModule implements LevelVariantModule {
  /// The module, with the decoded `assets/config/hexa-sort.json` and the
  /// levels of [_levels], whose games are wired by [_wiring], on the cell
  /// shapes of [_topologies], with which its downloaded levels are checked.
  const HexaSortModule(
    this._config,
    this._levels,
    this._wiring,
    this._topologies, {
    required this.maxPowers,
  });

  /// The `gameId` of Hexa Sort in the contract.
  static const id = 'hexa-sort';

  /// The asset with the scoring values (RNF-11, D-193) and the default
  /// board per topology (RN-TOP-11).
  static const configAsset = 'assets/config/hexa-sort.json';

  /// The best attempt of a level (RN-HS-71) over the attempts the app
  /// keeps (D-230): what a won level is compared with, and the rule the
  /// download of the progress consolidates Hexa Sort with (D-213).
  static final _bestAttempt = sortBestAttempt<LevelAttempt>(
    moves: (attempt) => attempt.moves,
    // Every attempt of Hexa Sort has a score (RN-HS-60); the field is
    // optional only for variants that do not score.
    score: (attempt) => attempt.score ?? 0,
  );

  final Map<String, Object?> _config;
  final ILevelRepository _levels;
  final GameWiring _wiring;
  final TopologyRegistry _topologies;
  final int maxPowers;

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
  EventSounds get sounds => const SortEventSounds();

  @override
  HowToPlay get howToPlay => sortHowToPlay;

  @override
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options) {
    final board = const BoardConfigMapper().boardOf(_config, entry.topology.id);
    final scoring = const SortScoringMapper().scoringOf(_config);
    final game = GameKey(gameId, entry.topology.id);
    return BlocProvider(
      create: (_) => _wiring.cubitFor<C, ColorStack, SortMove<C>, SortState<C>>(
        (savedGames, owner) => LevelCatalogStartGame(
          _levels,
          savedGames,
          owner,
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
        ),
        game,
        options,
        codec: SortStateCodec<C>(
          CellJson(entry.topology, entry.coordOf, entry.cellOf),
        ),
        keepsRecord: false,
        powerMoveOf: sortPowerMoveOf<C>,
        // POD-03 supplies the dialog that can use or decline a rescue.
        offersPowerRescue: false,
        levelResultOf: (won, _) => LevelCompletedResult(
          game,
          levelId: won.levelId,
          moves: won.moves,
          score: won.score,
          model: _bestAttempt,
        ),
      )..start(),
      child: SortGameScreen<C>(
        layout: entry.layout,
        sounds: sounds,
        howToPlay: howToPlay,
      ),
    );
  }
}
