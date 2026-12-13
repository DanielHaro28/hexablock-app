import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../adapters/presentation/game/game_cubit.dart';
import '../frameworks/persistence/saved_game_storage.dart';
import 'game_launcher.dart' show SeedSource;
import 'sync_after_save.dart';

/// Builds the use case that starts the games of a variant over the
/// [savedGames] of its presenter, for the [owner] of the game and its
/// [session] holder (D-243, T-32).
typedef StartGameFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = ICommandService<StartOptions, GameSnapshot<C, TState>> Function(
  ISavedGameRepository<TState> savedGames,
  GameOwner owner,
  ActiveGameSession<C, TCell, TMove, TState> session,
);

/// What every variant module needs to build the presenter of its game
/// (ARQ-03 §4, §6).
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
    this.canSpend = true,
  });

  final IProgressRepository progress;
  final IProfileRepository profiles;
  final IClock clock;
  final IUnitOfWork unitOfWork;
  final AspectChain chain;
  final SeedSource newSeed;
  final SavedGameRepositoryFactory savedGames;

  /// Whether honey and powers can be spent: not while playing without
  /// saving (RN-ECO-37).
  final bool canSpend;

  /// Reads the wallet of the owner of a game, to offer a rescue and to
  /// charge a power (RN-POD-11, 20): the app passes the `GetWalletUseCase`
  /// of the jar counter, so both read the same balance.
  final IWalletReader wallet;
  final ISpendLedgerRepository spends;
  final String Function() newSpendId;
  final void Function() afterSpending;
  final void Function() afterSavingProgress;

  static void _nothing() {}

  /// The presenter of a game of [game], saved as the game of the active
  /// profile (D-243), and started with [options].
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
    final owner = GameOwner(profiles, game);
    final writer = SaveProgressUseCase(progress, owner, clock, unitOfWork);
    ICommandService<GameResult, VariantProgress> saveProgress() =>
        SyncAfterSave(
          chain.wrap(writer, name: 'SaveProgress'),
          afterSavingProgress,
        );
    final savedGames = this.savedGames.repositoryFor<TState>(codec);
    GameCompletion<TState> completionFor(
      GameSession<C, TCell, TMove, TState> session,
    ) => GameCompletion(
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
    final activeSession = ActiveGameSession<C, TCell, TMove, TState>(
      completionFor: saves ? completionFor : null,
    );
    return GameCubit<C, TCell, TMove, TState>(
      checkOwner: chain.wrap(
        CheckGameOwnerUseCase(owner),
        name: 'CheckGameOwner',
      ),
      handlesCompletion: saves,
      startGame: chain.wrap(
        startGameFor(savedGames, owner, activeSession),
        name: 'StartGame',
        measured: true,
      ),
      options: options,
      applyMove: chain.wrap(
        ApplyMoveUseCase(
          activeSession,
          savedGames,
          owner,
          wallet: offersPowerRescue && canSpend ? wallet : null,
          saves: saves,
        ),
        name: 'ApplyMove',
        budget: AspectChain.frameBudget,
        describe: MoveDescriber(activeSession),
      ),
      // Not logged: a variant that drags its moves checks one on every step
      // of the drag (D-138).
      checkMove: chain.wrap(
        CheckMoveUseCase(activeSession),
        name: 'CheckMove',
        logged: false,
        budget: AspectChain.frameBudget,
      ),
      undoMove: chain.wrap(
        UndoMoveUseCase(activeSession, savedGames, owner),
        name: 'Undo',
        budget: AspectChain.frameBudget,
      ),
      redoMove: chain.wrap(
        RedoMoveUseCase(activeSession, savedGames, owner),
        name: 'Redo',
        budget: AspectChain.frameBudget,
      ),
      continuePlaying: chain.wrap(
        ContinuePlayingUseCase(activeSession, savedGames, owner),
        name: 'ContinuePlaying',
      ),
      pauseGame: chain.wrap(
        PauseGameUseCase(activeSession, savedGames, owner),
        name: 'PauseGame',
      ),
      resumeGame: chain.wrap(
        ResumeGameUseCase(activeSession),
        name: 'ResumeGame',
      ),
      discardGame: chain.wrap(
        LeaveGameUseCase(activeSession, savedGames, owner, discard: true),
        name: 'DiscardGame',
      ),
      leaveGame: chain.wrap(
        LeaveGameUseCase(activeSession, savedGames, owner),
        name: 'LeaveGame',
      ),
      endRescue: chain.wrap(
        EndRescueUseCase(activeSession, savedGames, owner),
        name: 'EndRescue',
      ),
      closeGame: chain.wrap(CloseGameUseCase(activeSession), name: 'CloseGame'),
      readActiveTime: () => activeSession.activeTime,
      powerMoveOf: powerMoveOf,
      usePower: powerMoveOf == null
          ? null
          : SyncAfterSave(
              chain.wrap(
                UsePowerUseCase(
                  activeSession,
                  savedGames,
                  owner,
                  wallet,
                  spends,
                  unitOfWork,
                  clock,
                  newSpendId,
                  saves: saves,
                ),
                name: 'UsePower',
                measured: true,
                describe: PowerMoveDescriber(activeSession),
              ),
              afterSpending,
              saved: (result) => switch (result.move) {
                AcceptedMove(:final outcome) =>
                  outcome != const Victory(canContinue: true),
                RejectedMove() => false,
              },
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
