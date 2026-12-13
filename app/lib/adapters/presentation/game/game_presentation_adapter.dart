import 'package:hexa_application/hexa_application.dart';

import 'game_presentation_models.dart';

/// Variant-specific visual translator used by [GamePresentationAdapter] (T-33).
///
/// Implemented in Layer 3/4 per variant family without introducing variant
/// names into `hexa_application` or the shared adapter.
abstract interface class IVariantPresentationMapper<
  TCellData,
  TEventData,
  TPreviewData,
  TExtra,
  TCellVisual,
  TEventVisual,
  TPreviewVisual,
  TExtraVisual
> {
  TCellVisual cellVisual(TCellData data);

  TEventVisual eventVisual(TEventData data);

  TPreviewVisual previewVisual(TPreviewData data);

  TExtraVisual extraVisual(TExtra extra);
}

/// Translates immutable Layer 2 projections into Layer 3 presentation models
/// without depending on `hexa_engine` or `package:flutter` (T-33).
final class GamePresentationAdapter<
  TCellData,
  TEventData,
  TPreviewData,
  TExtra,
  TCellVisual,
  TEventVisual,
  TPreviewVisual,
  TExtraVisual
> {
  const GamePresentationAdapter(this._mapper);

  final IVariantPresentationMapper<
    TCellData,
    TEventData,
    TPreviewData,
    TExtra,
    TCellVisual,
    TEventVisual,
    TPreviewVisual,
    TExtraVisual
  >
  _mapper;

  GameViewReady<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  fromState(
    GameStateProjection<TCellData, TExtra> state, {
    List<GameEventViewModel<TEventVisual>> events = const [],
    int eventBatchId = 0,
    RejectionViewModel? rejection,
    AppFailure? failure,
    MovePreviewViewModel<TPreviewVisual>? preview,
    int? record,
    bool recordKnown = true,
    bool newRecord = false,
    LevelAttempt? bestAttempt,
  }) => GameViewReady(
    board: _adaptBoard(state.board),
    score: state.score,
    phase: _adaptPhase(state.phase),
    actions: _adaptActions(state.actions),
    extra: _mapper.extraVisual(state.extra),
    events: events,
    eventBatchId: eventBatchId,
    rejection: rejection,
    failure: failure,
    preview: preview,
    powersUsed: state.powersUsed,
    powers: switch (state.powers) {
      final p? => _adaptPowers(p),
      null => null,
    },
    levelId: state.levelId,
    activeTime: state.activeTime,
    record: record,
    recordKnown: recordKnown,
    newRecord: newRecord,
    bestAttempt: bestAttempt,
  );

  GameViewReady<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  fromTurnOutcome(
    TurnOutcomeProjection<TCellData, TEventData, TExtra> outcome, {
    required int eventBatchId,
    AppFailure? failure,
    int? record,
    bool recordKnown = true,
    bool newRecord = false,
    LevelAttempt? bestAttempt,
  }) => fromState(
    outcome.state,
    events: [for (final event in outcome.events) _adaptEvent(event)],
    eventBatchId: eventBatchId,
    rejection: switch (outcome.rejection) {
      final r? => _adaptRejection(r),
      null => null,
    },
    failure: failure ?? outcome.completionFailure,
    record: record,
    recordKnown: recordKnown,
    newRecord: newRecord,
    bestAttempt: bestAttempt,
  );

  GameViewReady<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  fromEndRescueOutcome(
    EndRescueOutcomeProjection<TCellData, TExtra> outcome, {
    int? record,
    bool recordKnown = true,
    bool newRecord = false,
    LevelAttempt? bestAttempt,
  }) => fromState(
    outcome.state,
    record: record,
    recordKnown: recordKnown,
    newRecord: newRecord,
    bestAttempt: bestAttempt,
  );

  MovePreviewViewModel<TPreviewVisual> fromPreview(
    MovePreviewProjection<TPreviewData> preview,
  ) => MovePreviewViewModel<TPreviewVisual>(
    move: _mapper.previewVisual(preview.move),
    rejection: switch (preview.rejection) {
      final r? => _adaptRejection(r),
      null => null,
    },
  );

  BoardViewModel<TCellVisual> _adaptBoard(BoardProjection<TCellData> board) =>
      BoardViewModel<TCellVisual>([
        for (final cell in board.cells)
          BoardCellViewModel<TCellVisual>(
            coordKey: cell.coordKey,
            content: switch (cell.content) {
              final data? => _mapper.cellVisual(data),
              null => null,
            },
          ),
      ]);

  GamePhaseViewModel _adaptPhase(GamePhaseProjection phase) => switch (phase) {
    PlayingPhaseProjection() => const PlayingViewModel(),
    ResolvingPhaseProjection() => const ResolvingViewModel(),
    RescuePhaseProjection() => const RescueViewModel(),
    PausedPhaseProjection(:final inRescue) => PausedViewModel(
      inRescue: inRescue,
    ),
    VictoryPhaseProjection(:final canContinue) => VictoryViewModel(
      canContinue: canContinue,
    ),
    GameOverPhaseProjection() => const GameOverViewModel(),
  };

  GameActionsViewModel _adaptActions(GameActionsProjection actions) =>
      GameActionsViewModel(
        canPause: actions.canPause,
        canResume: actions.canResume,
        canContinue: actions.canContinue,
        canEndRescue: actions.canEndRescue,
        isEnded: actions.isEnded,
        canUndo: actions.canUndo,
        canRedo: actions.canRedo,
        undoSteps: actions.undoSteps,
        supportsPowers: actions.supportsPowers,
        awaitingPayment: actions.awaitingPayment,
      );

  GamePowersViewModel _adaptPowers(GamePowersProjection powers) =>
      GamePowersViewModel(
        available: powers.available.map(_adaptPowerSpec),
        rescue: powers.rescue.map(_adaptPowerSpec),
        used: powers.used,
        max: powers.max,
      );

  PowerSpecViewModel _adaptPowerSpec(PowerSpecProjection spec) =>
      PowerSpecViewModel(
        id: spec.id,
        target: switch (spec.target) {
          PowerTargetProjection.none => PowerTargetViewModel.none,
          PowerTargetProjection.cell => PowerTargetViewModel.cell,
          PowerTargetProjection.twoCells => PowerTargetViewModel.twoCells,
          PowerTargetProjection.trayPiece => PowerTargetViewModel.trayPiece,
        },
      );

  RejectionViewModel _adaptRejection(RejectionProjection rejection) =>
      RejectionViewModel(rejection.code, details: rejection.details);

  GameEventViewModel<TEventVisual> _adaptEvent(
    GameEventProjection<TEventData> event,
  ) => switch (event) {
    PhaseChangedEventProjection(:final from, :final to) =>
      PhaseChangedViewModel(_adaptPhase(from), _adaptPhase(to)),
    ScoreChangedEventProjection(:final from, :final to) =>
      ScoreChangedViewModel(from, to),
    StateRestoredEventProjection() => const StateRestoredViewModel(),
    MoveRejectedEventProjection(:final rejection) => MoveRejectedViewModel(
      _adaptRejection(rejection),
    ),
    VariantEventProjection(:final data) => VariantEventViewModel(
      _mapper.eventVisual(data),
    ),
  };
}
