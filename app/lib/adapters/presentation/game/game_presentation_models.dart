import 'package:hexa_application/hexa_application.dart';

/// Result of a single input, independent of any later screen refresh.
enum MoveDisposition { accepted, rejected, ignored, failed }

/// Immutable presentation model of a single board cell (T-33).
///
/// Contains no `hexa_engine`, `hexa_topologies`, `hexa_variants`, or Flutter
/// types.
final class BoardCellViewModel<TCellVisual> {
  const BoardCellViewModel({required this.coordKey, required this.content});

  final String coordKey;
  final TCellVisual? content;

  bool get isOccupied => content != null;

  @override
  bool operator ==(Object other) =>
      other is BoardCellViewModel<TCellVisual> &&
      other.coordKey == coordKey &&
      other.content == content;

  @override
  int get hashCode => Object.hash(coordKey, content);

  @override
  String toString() => 'BoardCellViewModel($coordKey: $content)';
}

/// Immutable presentation model of the board in reading order (T-33).
final class BoardViewModel<TCellVisual> {
  factory BoardViewModel(Iterable<BoardCellViewModel<TCellVisual>> cells) {
    final list = List<BoardCellViewModel<TCellVisual>>.unmodifiable(cells);
    final byKey = Map<String, BoardCellViewModel<TCellVisual>>.unmodifiable({
      for (final cell in list) cell.coordKey: cell,
    });
    return BoardViewModel._(list, byKey);
  }

  const BoardViewModel._(this.cells, this._byKey);

  final List<BoardCellViewModel<TCellVisual>> cells;
  final Map<String, BoardCellViewModel<TCellVisual>> _byKey;

  int get cellCount => cells.length;

  int get occupiedCount => cells.where((cell) => cell.isOccupied).length;

  bool get isFull => occupiedCount == cells.length;

  BoardCellViewModel<TCellVisual>? cellByKey(String coordKey) =>
      _byKey[coordKey];

  @override
  bool operator ==(Object other) =>
      other is BoardViewModel<TCellVisual> && _sameCells(other.cells);

  bool _sameCells(List<BoardCellViewModel<TCellVisual>> others) {
    if (others.length != cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      if (others[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(cells);
}

/// Presentation model of the actions available on the game screen (T-33).
final class GameActionsViewModel {
  const GameActionsViewModel({
    required this.canPause,
    required this.canResume,
    required this.canContinue,
    required this.canEndRescue,
    required this.isEnded,
    required this.canUndo,
    required this.canRedo,
    required this.undoSteps,
    required this.supportsPowers,
    required this.awaitingPayment,
  });

  final bool canPause;
  final bool canResume;
  final bool canContinue;
  final bool canEndRescue;
  final bool isEnded;
  final bool? canUndo;
  final bool? canRedo;
  final int undoSteps;
  final bool supportsPowers;
  final bool awaitingPayment;

  @override
  bool operator ==(Object other) =>
      other is GameActionsViewModel &&
      other.canPause == canPause &&
      other.canResume == canResume &&
      other.canContinue == canContinue &&
      other.canEndRescue == canEndRescue &&
      other.isEnded == isEnded &&
      other.canUndo == canUndo &&
      other.canRedo == canRedo &&
      other.undoSteps == undoSteps &&
      other.supportsPowers == supportsPowers &&
      other.awaitingPayment == awaitingPayment;

  @override
  int get hashCode => Object.hash(
    canPause,
    canResume,
    canContinue,
    canEndRescue,
    isEnded,
    canUndo,
    canRedo,
    undoSteps,
    supportsPowers,
    awaitingPayment,
  );
}

/// Engine-independent presentation model of the game phase (T-33).
sealed class GamePhaseViewModel {
  const GamePhaseViewModel();

  bool get acceptsMoves => this is PlayingViewModel || this is RescueViewModel;

  @override
  bool operator ==(Object other) => other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class PlayingViewModel extends GamePhaseViewModel {
  const PlayingViewModel();
}

final class ResolvingViewModel extends GamePhaseViewModel {
  const ResolvingViewModel();
}

final class RescueViewModel extends GamePhaseViewModel {
  const RescueViewModel();
}

final class PausedViewModel extends GamePhaseViewModel {
  const PausedViewModel({this.inRescue = false});

  final bool inRescue;

  @override
  bool operator ==(Object other) =>
      other is PausedViewModel && other.inRescue == inRescue;

  @override
  int get hashCode => Object.hash(PausedViewModel, inRescue);
}

final class VictoryViewModel extends GamePhaseViewModel {
  const VictoryViewModel({required this.canContinue});

  final bool canContinue;

  @override
  bool operator ==(Object other) =>
      other is VictoryViewModel && other.canContinue == canContinue;

  @override
  int get hashCode => Object.hash(VictoryViewModel, canContinue);
}

final class GameOverViewModel extends GamePhaseViewModel {
  const GameOverViewModel();
}

/// Presentation model of a move rejection (T-33).
final class RejectionViewModel {
  RejectionViewModel(this.code, {Map<String, String> details = const {}})
    : details = Map.unmodifiable(details);

  final String code;
  final Map<String, String> details;

  @override
  bool operator ==(Object other) =>
      other is RejectionViewModel &&
      other.code == code &&
      sameMap(other.details, details);

  @override
  int get hashCode => Object.hash(code, unorderedMapHash(details));
}

/// Target kind of a power in presentation models (T-33, POD-03).
enum PowerTargetViewModel { none, cell, twoCells, trayPiece }

/// Presentation model of a power specification (T-33, POD-03).
final class PowerSpecViewModel {
  const PowerSpecViewModel({required this.id, required this.target});

  final String id;
  final PowerTargetViewModel target;

  @override
  bool operator ==(Object other) =>
      other is PowerSpecViewModel && other.id == id && other.target == target;

  @override
  int get hashCode => Object.hash(id, target);
}

/// Presentation model of the powers available in a game (T-33, POD-03).
final class GamePowersViewModel {
  GamePowersViewModel({
    required Iterable<PowerSpecViewModel> available,
    required Iterable<PowerSpecViewModel> rescue,
    required this.used,
    required this.max,
  }) : available = List.unmodifiable(available),
       rescue = List.unmodifiable(rescue);

  final List<PowerSpecViewModel> available;
  final List<PowerSpecViewModel> rescue;
  final int used;
  final int max;

  @override
  bool operator ==(Object other) =>
      other is GamePowersViewModel &&
      other.used == used &&
      other.max == max &&
      _sameSpecs(other.available, available) &&
      _sameSpecs(other.rescue, rescue);

  static bool _sameSpecs(
    List<PowerSpecViewModel> a,
    List<PowerSpecViewModel> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(used, max, Object.hashAll(available), Object.hashAll(rescue));
}

/// Presentation model of a move preview while dragging/hovering (T-33).
final class MovePreviewViewModel<TPreviewVisual> {
  const MovePreviewViewModel({required this.move, this.rejection});

  final TPreviewVisual move;
  final RejectionViewModel? rejection;

  bool get isValid => rejection == null;

  @override
  bool operator ==(Object other) =>
      other is MovePreviewViewModel<TPreviewVisual> &&
      other.move == move &&
      other.rejection == rejection;

  @override
  int get hashCode => Object.hash(move, rejection);
}

/// Presentation model of a game event in execution order (T-33).
sealed class GameEventViewModel<TEventVisual> {
  const GameEventViewModel();
}

final class PhaseChangedViewModel<TEventVisual>
    extends GameEventViewModel<TEventVisual> {
  const PhaseChangedViewModel(this.from, this.to);

  final GamePhaseViewModel from;
  final GamePhaseViewModel to;

  @override
  bool operator ==(Object other) =>
      other is PhaseChangedViewModel<TEventVisual> &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(PhaseChangedViewModel, from, to);
}

final class ScoreChangedViewModel<TEventVisual>
    extends GameEventViewModel<TEventVisual> {
  const ScoreChangedViewModel(this.from, this.to);

  final int from;
  final int to;

  @override
  bool operator ==(Object other) =>
      other is ScoreChangedViewModel<TEventVisual> &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(ScoreChangedViewModel, from, to);
}

final class StateRestoredViewModel<TEventVisual>
    extends GameEventViewModel<TEventVisual> {
  const StateRestoredViewModel();

  @override
  bool operator ==(Object other) =>
      other is StateRestoredViewModel<TEventVisual>;

  @override
  int get hashCode => (StateRestoredViewModel).hashCode;
}

final class MoveRejectedViewModel<TEventVisual>
    extends GameEventViewModel<TEventVisual> {
  const MoveRejectedViewModel(this.rejection);

  final RejectionViewModel rejection;

  @override
  bool operator ==(Object other) =>
      other is MoveRejectedViewModel<TEventVisual> &&
      other.rejection == rejection;

  @override
  int get hashCode => Object.hash(MoveRejectedViewModel, rejection);
}

final class VariantEventViewModel<TEventVisual>
    extends GameEventViewModel<TEventVisual> {
  const VariantEventViewModel(this.visual);

  final TEventVisual visual;

  @override
  bool operator ==(Object other) =>
      other is VariantEventViewModel<TEventVisual> && other.visual == visual;

  @override
  int get hashCode => Object.hash(VariantEventViewModel, visual);
}

/// Engine-independent game screen state for T-34 and T-35 migration (T-33).
sealed class GameViewState<
  TCellVisual,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
> {
  const GameViewState();
}

final class GameViewLoading<
  TCellVisual,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
>
    extends
        GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual> {
  const GameViewLoading();

  @override
  bool operator ==(Object other) =>
      other
          is GameViewLoading<
            TCellVisual,
            TPreviewVisual,
            TEventVisual,
            TExtraVisual
          >;

  @override
  int get hashCode => (GameViewLoading).hashCode;
}

final class GameViewNotStarted<
  TCellVisual,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
>
    extends
        GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual> {
  const GameViewNotStarted(this.failure);

  final AppFailure failure;

  @override
  bool operator ==(Object other) =>
      other
          is GameViewNotStarted<
            TCellVisual,
            TPreviewVisual,
            TEventVisual,
            TExtraVisual
          > &&
      other.failure == failure;

  @override
  int get hashCode => failure.hashCode;
}

final class GameViewReady<
  TCellVisual,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
>
    extends
        GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual> {
  GameViewReady({
    required this.board,
    required this.score,
    required this.phase,
    required this.actions,
    required this.extra,
    Iterable<GameEventViewModel<TEventVisual>> events = const [],
    this.eventBatchId = 0,
    this.rejection,
    this.failure,
    this.preview,
    this.powersUsed = 0,
    this.powers,
    this.levelId,
    this.activeTime,
    this.record,
    this.recordKnown = true,
    this.newRecord = false,
    this.bestAttempt,
  }) : events = List.unmodifiable(events);

  final BoardViewModel<TCellVisual> board;
  final int score;
  final GamePhaseViewModel phase;
  final GameActionsViewModel actions;
  final TExtraVisual extra;
  final List<GameEventViewModel<TEventVisual>> events;
  final int eventBatchId;
  final RejectionViewModel? rejection;
  final AppFailure? failure;
  final MovePreviewViewModel<TPreviewVisual>? preview;
  final int powersUsed;
  final GamePowersViewModel? powers;
  final String? levelId;
  final Duration? activeTime;
  final int? record;
  final bool recordKnown;
  final bool newRecord;
  final LevelAttempt? bestAttempt;

  @override
  bool operator ==(Object other) =>
      other
          is GameViewReady<
            TCellVisual,
            TPreviewVisual,
            TEventVisual,
            TExtraVisual
          > &&
      other.board == board &&
      other.score == score &&
      other.phase == phase &&
      other.actions == actions &&
      other.extra == extra &&
      other.eventBatchId == eventBatchId &&
      other.rejection == rejection &&
      other.failure == failure &&
      other.preview == preview &&
      other.powersUsed == powersUsed &&
      other.powers == powers &&
      other.levelId == levelId &&
      other.activeTime == activeTime &&
      other.record == record &&
      other.recordKnown == recordKnown &&
      other.newRecord == newRecord &&
      other.bestAttempt == bestAttempt &&
      other.eventBatchId == eventBatchId &&
      _sameEvents(other.events);

  bool _sameEvents(List<GameEventViewModel<TEventVisual>> others) {
    if (others.length != events.length) return false;
    for (var i = 0; i < events.length; i++) {
      if (others[i] != events[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    board,
    score,
    phase,
    actions,
    extra,
    eventBatchId,
    rejection,
    failure,
    preview,
    powersUsed,
    powers,
    levelId,
    activeTime,
    record,
    recordKnown,
    newRecord,
    bestAttempt,
    eventBatchId,
    Object.hashAll(events),
  );
}
