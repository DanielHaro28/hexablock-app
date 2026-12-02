import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/mappers/board_config_mapper.dart';
import '../adapters/mappers/sort_level_mapper.dart';
import '../adapters/mappers/sort_scoring_mapper.dart';
import '../adapters/presentation/game/game_cubit.dart';
import '../adapters/repositories/memory_saved_game_repository.dart';
import '../frameworks/ui/hexa_sort/sort_game_screen.dart';
import 'level_catalog_start_game.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// Hexa Sort in the app: its default board, its scoring values, its
/// levels, its factory, its use cases and its screen (ARQ-02 §3.1).
///
/// Each game builds the factory from the levels the repository has when it
/// starts (D-188), each read by [SortLevelMapper] on the cell shape of the
/// game, so the factory and the level selection never see different levels.
/// Each use case is wrapped by the app's [AspectChain] (ARQ-03 §5.3).
final class HexaSortModule implements VariantModule {
  /// The module, with the decoded `assets/config/hexa-sort.json`, the
  /// levels of [_levels] and its use cases wrapped by [_chain].
  const HexaSortModule(this._config, this._levels, this._chain);

  /// The `gameId` of Hexa Sort in the contract.
  static const id = 'hexa-sort';

  /// The asset with the scoring values (RNF-11, D-191) and the default
  /// board per topology (RN-TOP-11).
  static const configAsset = 'assets/config/hexa-sort.json';

  final Map<String, Object?> _config;
  final ILevelRepository _levels;
  final AspectChain _chain;

  @override
  String get gameId => id;

  @override
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options) {
    final board = const BoardConfigMapper().boardOf(_config, entry.topology.id);
    final scoring = const SortScoringMapper().scoringOf(_config);
    final key = SavedGameKey(
      ProfileId.guest,
      GameKey(gameId, entry.topology.id),
    );
    // In memory until NAV-04 brings Drift saved_games + codec (D-136, D-156).
    final savedGames = MemorySavedGameRepository<SortState<C>>();
    return BlocProvider(
      create: (_) => GameCubit<C, ColorStack, PlaceStack<C>, SortState<C>>(
        startGame: _chain.wrap(
          LevelCatalogStartGame<C, ColorStack, PlaceStack<C>, SortState<C>>(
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
          name: 'StartGame',
          measured: true,
        ),
        options: options,
        applyMoveFor: (session) => _chain.wrap(
          ApplyMoveUseCase(session, savedGames, key),
          name: 'ApplyMove',
          budget: AspectChain.frameBudget,
          describe: MoveDescriber(session),
        ),
        // Not logged, as in every variant (D-138).
        checkMoveFor: (session) => _chain.wrap(
          CheckMoveUseCase(session),
          name: 'CheckMove',
          logged: false,
          budget: AspectChain.frameBudget,
        ),
      )..start(),
      child: SortGameScreen<C>(layout: entry.layout),
    );
  }
}
