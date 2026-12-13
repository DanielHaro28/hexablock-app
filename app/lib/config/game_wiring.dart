import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../adapters/presentation/game/game_cubit.dart';
import '../frameworks/persistence/drift_saved_game_repository.dart';
import '../frameworks/persistence/saved_game_store.dart';
import 'game_launcher.dart' show SeedSource;
import 'sync_after_save.dart';

/// Builds the use case that starts the games of a variant over the
/// [savedGames] of its presenter, for the [owner] of the game, who reads
/// the active profile when each game starts (see [GameWiring.cubitFor],
/// D-243).
typedef StartGameFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> =
    ICommandService<StartOptions, GameSession<C, TCell, TMove, TState>>
    Function(ISavedGameRepository<TState> savedGames, GameOwner owner);

/// What every variant module needs to build the presenter of its game
/// (ARQ-03 §4, §6): the progress repository and the active profile for the
/// records, the clock that dates them, the unit of work around each save
/// (D-158), the queue of the saved games (D-37), the [AspectChain] that wraps
/// every use case (ARQ-03 §5.3) and the seed of each new game the player asks
/// for (RN-COM-45).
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
    required this.savedGames,
    required this.wallet,
    required this.spends,
    required this.newSpendId,
    required this.afterSpending,
    this.afterSavingProgress = _nothing,
  });

  /// Where the records and the completed levels are kept (RN-HL-70,
  /// RN-HM-70, RN-COM-73).
  final IProgressRepository progress;

  /// The active profile, owner of the records and the completed levels.
  final IProfileRepository profiles;

  /// The dates of the records.
  final IClock clock;

  /// Each save of the progress runs inside one of its units (D-158).
  final IUnitOfWork unitOfWork;

  /// Wraps every use case with the aspects of ARQ-03 §5.3.
  final AspectChain chain;

  /// Draws the seed of a new game started from the game screen (RN-COM-45).
  final SeedSource newSeed;

  /// The queue of the saved games, shared by every game (D-172).
  final SavedGameStore savedGames;

  /// Reads the wallet of the owner of a game, to offer a rescue and to
  /// charge a power (RN-POD-11, 20): the app passes the `GetWalletUseCase`
  /// of the jar counter, so both read the same balance.
  final IWalletReader wallet;
  final ISpendLedgerRepository spends;
  final String Function() newSpendId;
  final void Function() afterSpending;

  /// Runs, without being waited for, each time a game saved its progress:
  /// the app asks for a sync there (RF-72, D-223).
  final void Function() afterSavingProgress;

  static void _nothing() {}

  /// The presenter of a game of [game], saved as the game of the active
  /// profile (D-243), and started with [options]
  /// by the use case that [startGameFor] builds over the saved games of the
  /// presenter; it keeps the record of the game (a high score, D-142) only
  /// when [keepsRecord].
  ///
  /// [codec] writes the states of the variant on the device (D-156).
  /// [offersPowerRescue] requires a screen that can show rescue actions.
  ///
  /// A variant without levels starts with its family
  /// (`(savedGames, owner) => StartGameUseCase(family, savedGames, owner)`); one
  /// played by levels builds its family from the levels it reads at each
  /// start (`LevelCatalogStartGame`, D-188). A variant whose screen shows
  /// no record (Hexa Sort, DIS-09) passes `keepsRecord: false`.
  ///
  /// A variant played by levels gives [levelResultOf]: what a won game is
  /// worth, with its level, its attempt and the variant's rule of the best
  /// attempt. The level is then kept as completed when the player wins it
  /// (RN-COM-73, D-195, D-230). A game keeps its record or its levels,
  /// never both: [keepsRecord] goes with no [levelResultOf].
  ///
  /// With [offersNewGame], the screen offers a new game with a new seed
  /// (RN-HM-51). A variant by levels also needs its level (D-125), so it
  /// does not offer one this way.
  GameCubit<C, TCell, TMove, TState> cubitFor<
    C extends Coord,
    TCell extends Object,
    TMove,
    TState extends GameState<C, TCell>
  >(
    StartGameFor<C, TCell, TMove, TState> startGameFor,
    GameKey game,
    StartOptions options, {
    required IGameStateCodec<TState> codec,
    required bool keepsRecord,
    LevelCompletedResult Function(TState won, Duration? activeTime)?
    levelResultOf,
    bool offersNewGame = false,
    PowerMoveOf<TMove>? powerMoveOf,
    bool offersPowerRescue = true,
    bool saves = true,
  }) {
    // The profile active when a game starts owns it (D-243).
    final owner = GameOwner(profiles, game);
    // A game that saved its progress asks for a sync (RF-72, D-223). Built
    // only for a game that keeps a record or its levels, never both.
    final writer = SaveProgressUseCase(progress, owner, clock, unitOfWork);
    ICommandService<GameResult, VariantProgress> saveProgress() =>
        SyncAfterSave(
          chain.wrap(writer, name: 'SaveProgress'),
          afterSavingProgress,
        );
    final savedGames = DriftSavedGameRepository<TState>(this.savedGames, codec);
    final completions = Expando<GameCompletion<TState>>();
    GameCompletion<TState> completionFor(
      GameSession<C, TCell, TMove, TState> session,
    ) => completions[session] ??= GameCompletion(
      savedGames,
      owner.key,
      unitOfWork,
      writer,
      (state, outcome, activeTime) {
        final used = session.powers?.powersUsed(state) ?? 0;
        if (keepsRecord) {
          return HighScoreResult(game, state.score, powersUsed: used);
        }
        if (outcome is! Victory) return null;
        return levelResultOf?.call(state, activeTime).withPowersUsed(used);
      },
      afterSavingProgress,
      afterSpending,
      chain.wrap(
        FinishGameUseCase(savedGames, owner.key, unitOfWork, writer),
        name: 'FinishGame',
      ),
    );
    return GameCubit<C, TCell, TMove, TState>(
      checkOwner: chain.wrap(
        CheckGameOwnerUseCase(owner),
        name: 'CheckGameOwner',
      ),
      completionFor: saves ? completionFor : null,
      startGame: chain.wrap(
        startGameFor(savedGames, owner),
        name: 'StartGame',
        measured: true,
      ),
      options: options,
      applyMoveFor: (session) => chain.wrap(
        ApplyMoveUseCase(
          session,
          savedGames,
          owner,
          completion: saves ? completionFor(session) : null,
          wallet: offersPowerRescue ? wallet : null,
          saves: saves,
        ),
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
        UndoMoveUseCase(session, savedGames, owner),
        name: 'Undo',
        budget: AspectChain.frameBudget,
      ),
      redoMoveFor: (session) => chain.wrap(
        RedoMoveUseCase(session, savedGames, owner),
        name: 'Redo',
        budget: AspectChain.frameBudget,
      ),
      continuePlayingFor: (session) => chain.wrap(
        ContinuePlayingUseCase(
          session,
          savedGames,
          owner,
          completion: saves ? completionFor(session) : null,
        ),
        name: 'ContinuePlaying',
      ),
      pauseGameFor: (session) => chain.wrap(
        PauseGameUseCase(session, savedGames, owner),
        name: 'PauseGame',
      ),
      resumeGameFor: (session) =>
          chain.wrap(ResumeGameUseCase(session), name: 'ResumeGame'),
      discardGameFor: (session) => chain.wrap(
        LeaveGameUseCase(
          savedGames,
          owner,
          endRescue: session.engine.endRescue,
        ),
        name: 'DiscardGame',
      ),
      leaveGameFor: (session) => chain.wrap(
        LeaveGameUseCase(
          savedGames,
          owner,
          endRescue: session.engine.endRescue,
          finishGame: saves
              ? () => completionFor(session).choose(session.engine.state)
              : null,
        ),
        name: 'LeaveGame',
      ),
      powerMoveOf: powerMoveOf,
      usePowerFor: powerMoveOf == null
          ? null
          : (session) => SyncAfterSave(
              chain.wrap(
                UsePowerUseCase(
                  session,
                  savedGames,
                  owner,
                  wallet,
                  spends,
                  unitOfWork,
                  clock,
                  newSpendId,
                  completion: saves ? completionFor(session) : null,
                  saves: saves,
                ),
                name: 'UsePower',
                measured: true,
                describe: PowerMoveDescriber(session),
              ),
              afterSpending,
              saved: (result) =>
                  result is AcceptedMove<C, TState> &&
                  result.outcome != const Victory(canContinue: true),
            ),
      restartOptions: (levelId) =>
          StartNew(NewGameOptions(seed: newSeed(), levelId: levelId)),
      newGameOptions: offersNewGame
          ? () => StartNew(NewGameOptions(seed: newSeed()))
          : null,
      record: keepsRecord
          ? RecordUseCases(
              game: game,
              getProgress: chain.wrap(
                GetProgressUseCase(progress, profiles, owner: owner),
                name: 'GetProgress',
              ),
              saveProgress: saveProgress(),
            )
          : null,
      level: levelResultOf == null
          ? null
          : LevelProgressUseCases(
              resultOf: levelResultOf,
              saveProgress: saveProgress(),
            ),
    );
  }
}
