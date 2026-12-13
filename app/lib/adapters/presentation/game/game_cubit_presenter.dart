import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'game_cubit.dart';
import 'game_presentation_models.dart';
import 'game_presenter.dart';
import 'game_screen_state.dart';

/// Transitional Layer 3 presenter bridge adapting [GameCubit] to
/// [IGamePresenter] for the four variant screens until T-35 migrates them to
/// dedicated presentation mappers (T-34).
final class GameCubitPresenter<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements
        IGamePresenter<TCell, TMove, GameEvent<C>, TState>,
        IPowerGamePresenter<C> {
  GameCubitPresenter(this._cubit);

  final GameCubit<C, TCell, TMove, TState> _cubit;

  GameScreenState<C, TMove, TState>? _lastScreen;
  GameViewState<TCell, TMove, GameEvent<C>, TState>? _lastView;
  List<GameEvent<C>>? _lastEvents;
  int _eventBatchId = 0;

  @override
  GameViewState<TCell, TMove, GameEvent<C>, TState> get viewState =>
      _adapt(_cubit.state);

  @override
  late final Stream<GameViewState<TCell, TMove, GameEvent<C>, TState>>
  viewStream = _cubit.stream.map(_adapt);

  @override
  bool get isClosed => _cubit.isClosed;

  @override
  bool get keepsRecord => _cubit.keepsRecord;

  @override
  bool get offersNewGame => _cubit.offersNewGame;

  @override
  Duration? get activeTime => _cubit.activeTime;

  @override
  Future<bool> canReturnToGame() => _cubit.canReturnToGame();

  @override
  Future<void> pause() => _cubit.pause();

  @override
  Future<void> resume() => _cubit.resume();

  @override
  Future<bool> restart() => _cubit.restart();

  @override
  Future<bool> leave() => _cubit.leave();

  @override
  Future<void> undo() => _cubit.undo();

  @override
  Future<void> newGame() => _cubit.newGame();

  @override
  Future<void> continuePlaying() => _cubit.continuePlaying();

  @override
  Future<void> usePower(
    String powerId, [
    PowerTargetInput<C> target = const NoPowerTarget(),
  ]) => switch (target) {
    NoPowerTarget() => _cubit.usePower(powerId),
    CellPowerTarget(:final cell) => _cubit.usePower(powerId, cell),
    TwoCellsPowerTarget(:final first, :final second) => _cubit.usePower(
      powerId,
      (first, second),
    ),
    TrayPiecePowerTarget(:final index) => _cubit.usePower(powerId, index),
  };

  @override
  Future<void> endRescue() => _cubit.endRescue();

  GameViewState<TCell, TMove, GameEvent<C>, TState> _adapt(
    GameScreenState<C, TMove, TState> screen,
  ) {
    if (identical(screen, _lastScreen) && _lastView != null) {
      return _lastView!;
    }
    final adapted = switch (screen) {
      GameLoading() => GameViewLoading<TCell, TMove, GameEvent<C>, TState>(),
      GameNotStarted(:final failure) =>
        GameViewNotStarted<TCell, TMove, GameEvent<C>, TState>(failure),
      GameReady(
        :final state,
        :final phase,
        :final events,
        :final rejection,
        :final failure,
        :final preview,
        :final record,
        :final recordKnown,
        :final canPause,
        :final canUndo,
        :final canRedo,
        :final undoSteps,
        :final newRecord,
        :final bestAttempt,
      ) =>
        _adaptReady(
          state: state,
          phase: phase,
          events: events,
          rejection: rejection,
          failure: failure,
          preview: preview,
          record: record,
          recordKnown: recordKnown,
          canPause: canPause,
          canUndo: canUndo,
          canRedo: canRedo,
          undoSteps: undoSteps,
          newRecord: newRecord,
          bestAttempt: bestAttempt,
        ),
    };
    _lastScreen = screen;
    _lastView = adapted;
    return adapted;
  }

  GameViewReady<TCell, TMove, GameEvent<C>, TState> _adaptReady({
    required TState state,
    required GamePhase phase,
    required List<GameEvent<C>> events,
    required RejectionReason? rejection,
    required AppFailure? failure,
    required MovePreview<TMove>? preview,
    required int? record,
    required bool recordKnown,
    required bool canPause,
    required bool? canUndo,
    required bool? canRedo,
    required int undoSteps,
    required bool newRecord,
    required LevelAttempt? bestAttempt,
  }) {
    if (events.isNotEmpty && !identical(events, _lastEvents)) {
      _eventBatchId++;
      _lastEvents = events;
    }
    final real = _cubit.currentSnapshot;
    final powers = real?.powers;
    return GameViewReady<TCell, TMove, GameEvent<C>, TState>(
      board: BoardViewModel<TCell>([
        for (final coord in state.board.cells)
          BoardCellViewModel<TCell>(
            coordKey: coord.toString(),
            content: state.board.cell(coord),
          ),
      ]),
      score: state.score,
      phase: adaptGamePhaseViewModel(phase),
      actions: GameActionsViewModel(
        canPause: canPause,
        canResume: real?.canResume ?? (phase is PausedPhase),
        canContinue:
            real?.canContinue ?? (phase is VictoryPhase && phase.canContinue),
        canEndRescue: real?.canEndRescue ?? (phase is RescuePhase),
        isEnded:
            real?.isEnded ?? (phase is VictoryPhase || phase is GameOverPhase),
        canUndo: canUndo,
        canRedo: canRedo,
        undoSteps: undoSteps,
        supportsPowers: real?.supportsPowers ?? false,
        awaitingPayment: real?.awaitingPayment ?? false,
      ),
      extra: state,
      events: [for (final event in events) adaptGameEventViewModel(event)],
      eventBatchId: _eventBatchId,
      rejection: switch (rejection) {
        final r? => RejectionViewModel(r.toString()),
        null => null,
      },
      failure: failure,
      preview: switch (preview) {
        final p? => MovePreviewViewModel<TMove>(
          move: p.move,
          rejection: switch (p.rejection) {
            final r? => RejectionViewModel(r.toString()),
            null => null,
          },
        ),
        null => null,
      },
      powersUsed: real?.powersUsed ?? 0,
      powers: powers == null
          ? null
          : GamePowersViewModel(
              available: [
                for (final spec in powers.available) _adaptPowerSpec(spec),
              ],
              rescue: [for (final spec in powers.rescue) _adaptPowerSpec(spec)],
              used: powers.used,
              max: powers.max,
            ),
      levelId: switch (state) {
        ILevelBased(:final levelId) => levelId,
        _ => null,
      },
      activeTime: _cubit.activeTime,
      record: record,
      recordKnown: recordKnown,
      newRecord: newRecord,
      bestAttempt: bestAttempt,
    );
  }

  static PowerSpecViewModel _adaptPowerSpec(PowerSpec spec) =>
      PowerSpecViewModel(
        id: spec.id,
        target: switch (spec.target) {
          PowerTarget.none => PowerTargetViewModel.none,
          PowerTarget.cell => PowerTargetViewModel.cell,
          PowerTarget.twoCells => PowerTargetViewModel.twoCells,
          PowerTarget.trayPiece => PowerTargetViewModel.trayPiece,
        },
      );

  /// Shared phase mapper used by [GameCubitPresenter] and transitional bridges.
  static GamePhaseViewModel adaptPhase(GamePhase phase) =>
      adaptGamePhaseViewModel(phase);
}

/// Maps a domain [GamePhase] into a [GamePhaseViewModel] (DRY, T-34).
GamePhaseViewModel adaptGamePhaseViewModel(GamePhase phase) => switch (phase) {
  PlayingPhase() => const PlayingViewModel(),
  ResolvingPhase() => const ResolvingViewModel(),
  RescuePhase() => const RescueViewModel(),
  PausedPhase(:final inRescue) => PausedViewModel(inRescue: inRescue),
  VictoryPhase(:final canContinue) => VictoryViewModel(
    canContinue: canContinue,
  ),
  GameOverPhase() => const GameOverViewModel(),
};

/// Maps a domain [GameEvent] into a [GameEventViewModel] (DRY, T-34).
GameEventViewModel<GameEvent<C>> adaptGameEventViewModel<C extends Coord>(
  GameEvent<C> event,
) => switch (event) {
  PhaseChanged(:final from, :final to) => PhaseChangedViewModel(
    adaptGamePhaseViewModel(from),
    adaptGamePhaseViewModel(to),
  ),
  ScoreChanged(:final from, :final to) => ScoreChangedViewModel(from, to),
  StateRestored() => const StateRestoredViewModel(),
  MoveRejected(:final reason) => MoveRejectedViewModel(
    RejectionViewModel(reason.toString()),
  ),
  _ => VariantEventViewModel<GameEvent<C>>(event),
};
