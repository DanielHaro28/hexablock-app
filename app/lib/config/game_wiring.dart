import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../adapters/presentation/game/game_cubit.dart';
import '../adapters/repositories/memory_saved_game_repository.dart';

/// What every variant module needs to build the presenter of its game
/// (ARQ-03 §4, §6): the progress repository and the active profile for the
/// record, the clock that dates it, the unit of work around each save
/// (D-158), the [AspectChain] that wraps every use case (ARQ-03 §5.3) and
/// the seed of each new game the player asks for (RN-COM-45).
///
/// A module gives only what is its own (the configuration, the factory and
/// the screen); the use cases of the game are wired here once for every
/// variant, so a new variant does not copy them (EXTENSIBILITY.md).
final class GameWiring {
  /// The wiring with the app's [progress], [profiles], [clock], [unitOfWork]
  /// and [chain].
  const GameWiring({
    required this.progress,
    required this.profiles,
    required this.clock,
    required this.unitOfWork,
    required this.chain,
    required this.newSeed,
  });

  /// Where the records are kept (RN-HL-70, RN-HM-70).
  final IProgressRepository progress;

  /// The active profile, owner of the records.
  final IProfileRepository profiles;

  /// The dates of the records.
  final IClock clock;

  /// Each save of a record runs inside one of its units (D-158).
  final IUnitOfWork unitOfWork;

  /// Wraps every use case with the aspects of ARQ-03 §5.3.
  final AspectChain chain;

  /// Draws the seed of a new game started from the game screen (RN-COM-45).
  final int Function() newSeed;

  /// The presenter of a game of [family], saved under [key], started with
  /// [options], that keeps its record (a high score, D-142).
  GameCubit<C, TCell, TMove, TState> cubitFor<
    C extends Coord,
    TCell extends Object,
    TMove,
    TState extends GameState<C, TCell>
  >(
    VariantFamily<C, TCell, TMove, TState> family,
    SavedGameKey key,
    StartOptions options,
  ) {
    // In memory until NAV-04 brings Drift saved_games + codec (D-136, D-156).
    final savedGames = MemorySavedGameRepository<TState>();
    return GameCubit<C, TCell, TMove, TState>(
      startGame: chain.wrap(
        StartGameUseCase(family, savedGames, key),
        name: 'StartGame',
        measured: true,
      ),
      options: options,
      applyMoveFor: (session) => chain.wrap(
        ApplyMoveUseCase(session, savedGames, key),
        name: 'ApplyMove',
        budget: AspectChain.frameBudget,
        describe: MoveDescriber(session),
      ),
      // Not logged: a variant that drags its moves checks one on every step
      // of the drag (D-138).
      checkMoveFor: (session) => chain.wrap(
        CheckMoveUseCase(session),
        name: 'CheckMove',
        logged: false,
        budget: AspectChain.frameBudget,
      ),
      // Only built for a game that can undo (D-33).
      undoMoveFor: (session) => chain.wrap(
        UndoMoveUseCase(session, savedGames, key),
        name: 'Undo',
        budget: AspectChain.frameBudget,
      ),
      continuePlayingFor: (session) => chain.wrap(
        ContinuePlayingUseCase(session, savedGames, key),
        name: 'ContinuePlaying',
      ),
      // A game by levels will also need its level (D-125) when Fit and Sort
      // offer a new game from their screen.
      newGameOptions: () => StartNew(NewGameOptions(seed: newSeed())),
      record: RecordUseCases(
        game: key.game,
        getProgress: chain.wrap(
          GetProgressUseCase(progress, profiles),
          name: 'GetProgress',
        ),
        saveProgress: chain.wrap(
          SaveProgressUseCase(progress, profiles, clock, unitOfWork),
          name: 'SaveProgress',
        ),
      ),
    );
  }
}
