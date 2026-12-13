import 'package:hexa_engine/hexa_engine.dart';

import 'active_game_session.dart';
import 'game_projections.dart';

/// Typed extension hook allowing each variant family to supply its own
/// projected cell, event, preview, rejection, and extra state data without
/// introducing variant names into `hexa_application` (RNF-07, T-33).
abstract interface class IVariantProjectionMapper<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>,
  TCellData,
  TEventData,
  TPreviewData,
  TExtra
> {
  /// Stable opaque identifier for coordinate [coord].
  String coordKey(C coord);

  /// Projects a single occupied cell [cell] into an immutable value.
  TCellData cellData(TCell cell);

  /// Projects variant-specific state fields (e.g. tray, moves left, targets).
  TExtra extraOf(TState state);

  /// Projects a variant-specific [GameEvent] into [TEventData], or `null` if
  /// not recognized.
  TEventData? variantEventOf(GameEvent<C> event);

  /// Projects a [RejectionReason] into a [RejectionProjection].
  RejectionProjection rejectionOf(RejectionReason reason);

  /// Projects a pending [move] into [TPreviewData].
  TPreviewData previewOf(TMove move);
}

/// Pure, non-mutating projector from Layer 1/2 session outputs to
/// engine-independent [GameStateProjection]s (T-33).
///
/// Never executes or replays a turn: reads only already-computed snapshots,
/// move results, and events.
final class GameProjector<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>,
  TCellData,
  TEventData,
  TPreviewData,
  TExtra
> {
  const GameProjector(this._mapper);

  final IVariantProjectionMapper<
    C,
    TCell,
    TMove,
    TState,
    TCellData,
    TEventData,
    TPreviewData,
    TExtra
  >
  _mapper;

  /// Projects [snapshot] into an immutable [GameStateProjection].
  GameStateProjection<TCellData, TExtra> projectSnapshot(
    GameSnapshot<C, TState> snapshot,
  ) => GameStateProjection<TCellData, TExtra>(
    board: projectBoard(snapshot.state.board),
    score: snapshot.state.score,
    phase: projectPhase(snapshot.phase),
    actions: projectActions(snapshot),
    powersUsed: snapshot.powersUsed,
    levelId: snapshot.levelId,
    activeTime: snapshot.activeTime,
    token: snapshot.token,
    extra: _mapper.extraOf(snapshot.state),
    powers: switch (snapshot.powers) {
      final p? => GamePowersProjection(
        available: p.available.map(_projectPowerSpec),
        rescue: p.rescue.map(_projectPowerSpec),
        used: p.used,
        max: p.max,
      ),
      null => null,
    },
  );

  PowerSpecProjection _projectPowerSpec(PowerSpec spec) => PowerSpecProjection(
    id: spec.id,
    target: switch (spec.target) {
      PowerTarget.none => PowerTargetProjection.none,
      PowerTarget.cell => PowerTargetProjection.cell,
      PowerTarget.twoCells => PowerTargetProjection.twoCells,
      PowerTarget.trayPiece => PowerTargetProjection.trayPiece,
    },
  );

  /// Projects [board] preserving reading order without exposing [Board].
  BoardProjection<TCellData> projectBoard(Board<C, TCell> board) =>
      BoardProjection<TCellData>([
        for (final coord in board.cells)
          BoardCellProjection<TCellData>(
            coordKey: _mapper.coordKey(coord),
            content: switch (board.cell(coord)) {
              final cell? => _mapper.cellData(cell),
              null => null,
            },
          ),
      ]);

  /// Projects [phase] into [GamePhaseProjection].
  GamePhaseProjection projectPhase(GamePhase phase) => switch (phase) {
    PlayingPhase() => const PlayingPhaseProjection(),
    ResolvingPhase() => const ResolvingPhaseProjection(),
    RescuePhase() => const RescuePhaseProjection(),
    PausedPhase(:final inRescue) => PausedPhaseProjection(inRescue: inRescue),
    VictoryPhase(:final canContinue) => VictoryPhaseProjection(
      canContinue: canContinue,
    ),
    GameOverPhase() => const GameOverPhaseProjection(),
  };

  /// Projects the action availability flags of [snapshot].
  GameActionsProjection projectActions(GameSnapshot<C, TState> snapshot) =>
      GameActionsProjection(
        canPause: snapshot.canPause,
        canResume: snapshot.canResume,
        canContinue: snapshot.canContinue,
        canEndRescue: snapshot.canEndRescue,
        isEnded: snapshot.isEnded,
        canUndo: snapshot.canUndo,
        canRedo: snapshot.canRedo,
        undoSteps: snapshot.undoSteps,
        supportsPowers: snapshot.supportsPowers,
        awaitingPayment: snapshot.awaitingPayment,
      );

  /// Projects a single [RejectionReason].
  RejectionProjection projectRejection(RejectionReason reason) =>
      _mapper.rejectionOf(reason);

  /// Projects a single [GameEvent] while preserving its type and payload.
  GameEventProjection<TEventData> projectEvent(GameEvent<C> event) =>
      switch (event) {
        PhaseChanged(:final from, :final to) => PhaseChangedEventProjection(
          projectPhase(from),
          projectPhase(to),
        ),
        ScoreChanged(:final from, :final to) => ScoreChangedEventProjection(
          from,
          to,
        ),
        StateRestored() => const StateRestoredEventProjection(),
        MoveRejected(:final reason) => MoveRejectedEventProjection(
          projectRejection(reason),
        ),
        _ => switch (_mapper.variantEventOf(event)) {
          final data? => VariantEventProjection<TEventData>(data),
          null => throw StateError(
            'Unmapped variant GameEvent: ${event.runtimeType}',
          ),
        },
      };

  /// Projects [events] preserving their exact emission order.
  List<GameEventProjection<TEventData>> projectEvents(
    Iterable<GameEvent<C>> events,
  ) => List.unmodifiable([for (final event in events) projectEvent(event)]);

  /// Projects [outcome] into [GameOutcomeProjection].
  GameOutcomeProjection projectOutcome(GameOutcome outcome) =>
      switch (outcome) {
        Ongoing() => const OngoingOutcomeProjection(),
        Victory(:final canContinue) => VictoryOutcomeProjection(
          canContinue: canContinue,
        ),
        Defeat(:final canRescue) => DefeatOutcomeProjection(
          canRescue: canRescue,
        ),
      };

  /// Projects a move preview ([move] and optional [rejection]).
  MovePreviewProjection<TPreviewData> projectPreview(
    TMove move,
    RejectionReason? rejection,
  ) => MovePreviewProjection<TPreviewData>(
    move: _mapper.previewOf(move),
    rejection: rejection == null ? null : projectRejection(rejection),
  );

  /// Projects [outcome] from `ApplyMoveUseCase` or `UsePowerUseCase`.
  TurnOutcomeProjection<TCellData, TEventData, TExtra> projectTurnOutcome(
    GameTurnOutcome<C, TState> outcome,
  ) {
    final projectedState = projectSnapshot(outcome.snapshot);
    final events = projectEvents(outcome.move.events);
    return switch (outcome.move) {
      AcceptedMove(outcome: final moveOutcome) => TurnOutcomeProjection(
        accepted: true,
        outcome: projectOutcome(moveOutcome),
        rejection: null,
        events: events,
        state: projectedState,
        progress: outcome.progress,
        completedLevelId: outcome.completedLevelId,
        completionFailure: outcome.completionFailure,
      ),
      RejectedMove(:final reason) => TurnOutcomeProjection(
        accepted: false,
        outcome: null,
        rejection: projectRejection(reason),
        events: events,
        state: projectedState,
        progress: outcome.progress,
        completedLevelId: outcome.completedLevelId,
        completionFailure: outcome.completionFailure,
      ),
    };
  }

  /// Projects [outcome] from `EndRescueUseCase`.
  EndRescueOutcomeProjection<TCellData, TExtra> projectEndRescueOutcome(
    EndRescueOutcome<C, TState> outcome,
  ) => EndRescueOutcomeProjection(
    state: projectSnapshot(outcome.snapshot),
    progress: outcome.progress,
    completedLevelId: outcome.completedLevelId,
  );
}
