import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/codecs/cell_json.dart';
import '../adapters/codecs/sort_state_codec.dart';
import '../adapters/mappers/board_config_mapper.dart';
import '../adapters/mappers/sort_level_mapper.dart';
import '../adapters/mappers/sort_scoring_mapper.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/hexa_sort/sort_event_sounds.dart';
import '../frameworks/ui/hexa_sort/sort_game_screen.dart';
import 'game_wiring.dart';
import 'level_catalog_start_game.dart';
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
/// Hexa Sort (RN-HS-70, 71, D-230).
final class HexaSortModule implements VariantModule {
  /// The module, with the decoded `assets/config/hexa-sort.json` and the
  /// levels of [_levels], whose games are wired by [_wiring].
  const HexaSortModule(this._config, this._levels, this._wiring);

  /// The `gameId` of Hexa Sort in the contract.
  static const id = 'hexa-sort';

  /// The asset with the scoring values (RNF-11, D-193) and the default
  /// board per topology (RN-TOP-11).
  static const configAsset = 'assets/config/hexa-sort.json';

  /// The best attempt of a level (RN-HS-71) over the attempts the app
  /// keeps (D-230): what a won level is compared with, and the rule the
  /// download of the progress consolidates Hexa Sort with (D-213).
  static final bestAttempt = sortBestAttempt<LevelAttempt>(
    moves: (attempt) => attempt.moves,
    // Every attempt of Hexa Sort has a score (RN-HS-60); the field is
    // optional only for variants that do not score.
    score: (attempt) => attempt.score ?? 0,
  );

  final Map<String, Object?> _config;
  final ILevelRepository _levels;
  final GameWiring _wiring;

  @override
  String get gameId => id;

  @override
  EventSounds get sounds => const SortEventSounds();

  @override
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options) {
    final board = const BoardConfigMapper().boardOf(_config, entry.topology.id);
    final scoring = const SortScoringMapper().scoringOf(_config);
    final key = SavedGameKey(
      ProfileId.guest,
      GameKey(gameId, entry.topology.id),
    );
    return BlocProvider(
      create: (_) =>
          _wiring.cubitFor<C, ColorStack, PlaceStack<C>, SortState<C>>(
            (savedGames) => LevelCatalogStartGame(
              _levels,
              savedGames,
              key,
              (levels) => HexaSortFactory<C>({
                for (final level in levels)
                  level.id: const SortLevelMapper().fromDefinition(
                    level,
                    entry.topology,
                    board,
                    entry.coordOf,
                  ),
              }, scoring),
            ),
            key,
            options,
            codec: SortStateCodec<C>(
              CellJson(entry.topology, entry.coordOf, entry.cellOf),
            ),
            keepsRecord: false,
            levelResultOf: (won) => LevelCompletedResult(
              key.game,
              levelId: won.levelId,
              moves: won.moves,
              score: won.score,
              model: bestAttempt,
            ),
          )..start(),
      child: SortGameScreen<C>(layout: entry.layout, sounds: sounds),
    );
  }
}
