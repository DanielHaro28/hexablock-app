import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'game_cubit.dart';
import 'game_presentation_adapter.dart';
import 'game_presentation_models.dart';
import 'game_presenter.dart';
import 'game_screen_state.dart';

/// Resolves a contextual move preview using the current domain [state] when the
/// visual preview depends on board/tray geometry (e.g. Lines and Fit, T-35).
typedef ContextualPreviewResolver<TState, TMove, TPreviewVisual> =
    MovePreviewViewModel<TPreviewVisual>? Function(
      TState state,
      TMove move,
      RejectionReason? rejection,
    );

/// Generic Layer 3 presenter bridging [GameCubit] to [IGamePresenter] via
/// [GameProjector] and [GamePresentationAdapter] (T-33, T-35, DRY).
class ProjectedGamePresenter<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>,
  TCellData,
  TEventData,
  TPreviewData,
  TExtra,
  TCellVisual,
  TEventVisual,
  TPreviewVisual,
  TExtraVisual
>
    implements
        IGamePresenter<
          TCellVisual,
          TPreviewVisual,
          TEventVisual,
          TExtraVisual
        > {
  ProjectedGamePresenter({
    required this._cubit,
    required IVariantProjectionMapper<
      C,
      TCell,
      TMove,
      TState,
      TCellData,
      TEventData,
      TPreviewData,
      TExtra
    >
    projectionMapper,
    required IVariantPresentationMapper<
      TCellData,
      TEventData,
      TPreviewData,
      TExtra,
      TCellVisual,
      TEventVisual,
      TPreviewVisual,
      TExtraVisual
    >
    presentationMapper,
    this._previewResolver,
  }) : _projector = GameProjector(projectionMapper),
       _adapter = GamePresentationAdapter(presentationMapper);

  final GameCubit<C, TCell, TMove, TState> _cubit;
  final GameProjector<
    C,
    TCell,
    TMove,
    TState,
    TCellData,
    TEventData,
    TPreviewData,
    TExtra
  >
  _projector;
  final GamePresentationAdapter<
    TCellData,
    TEventData,
    TPreviewData,
    TExtra,
    TCellVisual,
    TEventVisual,
    TPreviewVisual,
    TExtraVisual
  >
  _adapter;
  final ContextualPreviewResolver<TState, TMove, TPreviewVisual>?
  _previewResolver;

  GameScreenState<C, TMove, TState>? _lastScreen;
  GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>?
  _lastView;
  List<GameEvent<C>>? _lastEvents;
  int _eventBatchId = 0;

  /// Exposes the wrapped [GameCubit] for variant-specific presenter methods in
  /// subclasses.
  GameCubit<C, TCell, TMove, TState> get cubit => _cubit;

  /// Exposes the current domain state if the game is ready, or `null`.
  TState? get currentDomainState => switch (_cubit.state) {
    GameReady(:final state) => state,
    _ => null,
  };

  @override
  GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  get viewState => _adapt(_cubit.state);

  @override
  late final Stream<
    GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  >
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
  Future<void> redo() => _cubit.redo();

  @override
  Future<void> newGame() => _cubit.newGame();

  @override
  Future<void> continuePlaying() => _cubit.continuePlaying();

  /// Submits a variant [move] to the cubit.
  Future<void> submitDomainMove(TMove move) => _cubit.submit(move);

  /// Requests a move preview for [move].
  Future<void> previewDomainMove(TMove move) => _cubit.preview(move);

  /// Clears the active move preview.
  void clearDomainPreview() => _cubit.clearPreview();

  GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual> _adapt(
    GameScreenState<C, TMove, TState> screen,
  ) {
    if (identical(screen, _lastScreen) && _lastView != null) {
      return _lastView!;
    }
    final adapted = switch (screen) {
      GameLoading() =>
        GameViewLoading<
          TCellVisual,
          TPreviewVisual,
          TEventVisual,
          TExtraVisual
        >(),
      GameNotStarted(:final failure) =>
        GameViewNotStarted<
          TCellVisual,
          TPreviewVisual,
          TEventVisual,
          TExtraVisual
        >(failure),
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

  GameViewReady<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  _adaptReady({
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
    final snapshot = GameSnapshot<C, TState>(
      state: state,
      phase: phase,
      canPause: canPause,
      canResume: phase is PausedPhase,
      canContinue: phase is VictoryPhase && phase.canContinue,
      canEndRescue: phase is RescuePhase,
      isEnded: phase is VictoryPhase || phase is GameOverPhase,
      canUndo: canUndo,
      canRedo: canRedo,
      undoSteps: undoSteps,
      powersUsed: 0,
      supportsPowers: false,
      levelId: switch (state) {
        ILevelBased(:final levelId) => levelId,
        _ => null,
      },
      awaitingPayment: false,
      activeTime: _cubit.activeTime,
      token: 0,
    );
    final projectedState = _projector.projectSnapshot(snapshot);
    final projectedEvents = _projector.projectEvents(events);
    final projectedRejection = rejection == null
        ? null
        : _projector.projectRejection(rejection);
    final outcome = TurnOutcomeProjection<TCellData, TEventData, TExtra>(
      accepted: rejection == null,
      outcome: null,
      rejection: projectedRejection,
      events: projectedEvents,
      state: projectedState,
      completionFailure: failure,
    );
    final baseReady = _adapter.fromTurnOutcome(
      outcome,
      failure: failure,
      record: record,
      recordKnown: recordKnown,
      newRecord: newRecord,
      bestAttempt: bestAttempt,
    );
    final resolvedPreview = switch (preview) {
      final p? =>
        _previewResolver != null
            ? _previewResolver(state, p.move, p.rejection)
            : _adapter.fromPreview(
                _projector.projectPreview(p.move, p.rejection),
              ),
      null => null,
    };
    return GameViewReady<
      TCellVisual,
      TPreviewVisual,
      TEventVisual,
      TExtraVisual
    >(
      board: baseReady.board,
      score: baseReady.score,
      phase: baseReady.phase,
      actions: baseReady.actions,
      extra: baseReady.extra,
      events: baseReady.events,
      eventBatchId: _eventBatchId,
      rejection: baseReady.rejection,
      failure: baseReady.failure,
      preview: resolvedPreview,
      powersUsed: baseReady.powersUsed,
      levelId: baseReady.levelId,
      activeTime: baseReady.activeTime,
      record: baseReady.record,
      recordKnown: baseReady.recordKnown,
      newRecord: baseReady.newRecord,
      bestAttempt: baseReady.bestAttempt,
    );
  }
}
