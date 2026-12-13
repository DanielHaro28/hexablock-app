import 'errors.dart';
import 'progress.dart';

/// Compares two maps by key and value regardless of insertion order.
bool sameMap<K, V>(Map<K, V> a, Map<K, V> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || b[entry.key] != entry.value) return false;
  }
  return true;
}

/// Computes an order-independent hash code for [map].
int unorderedMapHash<K, V>(Map<K, V> map) => Object.hashAllUnordered(
  map.entries.map((e) => Object.hash(e.key, e.value)),
);

/// Immutable projection of a single board cell (T-33).
///
/// Uses an opaque [coordKey] instead of engine coordinates so presentation
/// layers remain decoupled from `hexa_engine` and `hexa_topologies`.
final class BoardCellProjection<TCellData> {
  const BoardCellProjection({required this.coordKey, required this.content});

  final String coordKey;
  final TCellData? content;

  bool get isOccupied => content != null;

  @override
  bool operator ==(Object other) =>
      other is BoardCellProjection<TCellData> &&
      other.coordKey == coordKey &&
      other.content == content;

  @override
  int get hashCode => Object.hash(coordKey, content);

  @override
  String toString() => 'BoardCellProjection($coordKey: $content)';
}

/// Immutable projection of the game board in reading order (T-33).
final class BoardProjection<TCellData> {
  factory BoardProjection(Iterable<BoardCellProjection<TCellData>> cells) {
    final list = List<BoardCellProjection<TCellData>>.unmodifiable(cells);
    final byKey = Map<String, BoardCellProjection<TCellData>>.unmodifiable({
      for (final cell in list) cell.coordKey: cell,
    });
    return BoardProjection._(list, byKey);
  }

  const BoardProjection._(this.cells, this._byKey);

  final List<BoardCellProjection<TCellData>> cells;
  final Map<String, BoardCellProjection<TCellData>> _byKey;

  int get cellCount => cells.length;

  int get occupiedCount => cells.where((cell) => cell.isOccupied).length;

  bool get isFull => occupiedCount == cells.length;

  BoardCellProjection<TCellData>? cellByKey(String coordKey) =>
      _byKey[coordKey];

  @override
  bool operator ==(Object other) =>
      other is BoardProjection<TCellData> && _sameCells(other.cells);

  bool _sameCells(List<BoardCellProjection<TCellData>> others) {
    if (others.length != cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      if (others[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(cells);

  @override
  String toString() =>
      'BoardProjection(cells: $cellCount, occupied: $occupiedCount)';
}

/// Engine-independent projection of the current game phase (T-33).
sealed class GamePhaseProjection {
  const GamePhaseProjection();

  @override
  bool operator ==(Object other) => other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class PlayingPhaseProjection extends GamePhaseProjection {
  const PlayingPhaseProjection();

  @override
  String toString() => 'PlayingPhaseProjection()';
}

final class ResolvingPhaseProjection extends GamePhaseProjection {
  const ResolvingPhaseProjection();

  @override
  String toString() => 'ResolvingPhaseProjection()';
}

final class RescuePhaseProjection extends GamePhaseProjection {
  const RescuePhaseProjection();

  @override
  String toString() => 'RescuePhaseProjection()';
}

final class PausedPhaseProjection extends GamePhaseProjection {
  const PausedPhaseProjection({this.inRescue = false});

  final bool inRescue;

  @override
  bool operator ==(Object other) =>
      other is PausedPhaseProjection && other.inRescue == inRescue;

  @override
  int get hashCode => Object.hash(PausedPhaseProjection, inRescue);

  @override
  String toString() => inRescue
      ? 'PausedPhaseProjection(inRescue: true)'
      : 'PausedPhaseProjection()';
}

final class VictoryPhaseProjection extends GamePhaseProjection {
  const VictoryPhaseProjection({required this.canContinue});

  final bool canContinue;

  @override
  bool operator ==(Object other) =>
      other is VictoryPhaseProjection && other.canContinue == canContinue;

  @override
  int get hashCode => Object.hash(VictoryPhaseProjection, canContinue);

  @override
  String toString() => 'VictoryPhaseProjection(canContinue: $canContinue)';
}

final class GameOverPhaseProjection extends GamePhaseProjection {
  const GameOverPhaseProjection();

  @override
  String toString() => 'GameOverPhaseProjection()';
}

/// Immutable projection of the actions available in the current state (T-33).
final class GameActionsProjection {
  const GameActionsProjection({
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
      other is GameActionsProjection &&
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

/// Engine-independent projection of a move rejection reason (T-33).
final class RejectionProjection {
  RejectionProjection(this.code, {Map<String, String> details = const {}})
    : details = Map.unmodifiable(details);

  final String code;
  final Map<String, String> details;

  @override
  bool operator ==(Object other) =>
      other is RejectionProjection &&
      other.code == code &&
      sameMap(other.details, details);

  @override
  int get hashCode => Object.hash(code, unorderedMapHash(details));

  @override
  String toString() => 'RejectionProjection($code, details: $details)';
}

/// Engine-independent projection of a game event in execution order (T-33).
sealed class GameEventProjection<TEventData> {
  const GameEventProjection();
}

final class PhaseChangedEventProjection<TEventData>
    extends GameEventProjection<TEventData> {
  const PhaseChangedEventProjection(this.from, this.to);

  final GamePhaseProjection from;
  final GamePhaseProjection to;

  @override
  bool operator ==(Object other) =>
      other is PhaseChangedEventProjection<TEventData> &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(PhaseChangedEventProjection, from, to);

  @override
  String toString() => 'PhaseChangedEventProjection($from -> $to)';
}

final class ScoreChangedEventProjection<TEventData>
    extends GameEventProjection<TEventData> {
  const ScoreChangedEventProjection(this.from, this.to);

  final int from;
  final int to;

  @override
  bool operator ==(Object other) =>
      other is ScoreChangedEventProjection<TEventData> &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(ScoreChangedEventProjection, from, to);

  @override
  String toString() => 'ScoreChangedEventProjection($from -> $to)';
}

final class StateRestoredEventProjection<TEventData>
    extends GameEventProjection<TEventData> {
  const StateRestoredEventProjection();

  @override
  bool operator ==(Object other) =>
      other is StateRestoredEventProjection<TEventData>;

  @override
  int get hashCode => (StateRestoredEventProjection).hashCode;

  @override
  String toString() => 'StateRestoredEventProjection()';
}

final class MoveRejectedEventProjection<TEventData>
    extends GameEventProjection<TEventData> {
  const MoveRejectedEventProjection(this.rejection);

  final RejectionProjection rejection;

  @override
  bool operator ==(Object other) =>
      other is MoveRejectedEventProjection<TEventData> &&
      other.rejection == rejection;

  @override
  int get hashCode => Object.hash(MoveRejectedEventProjection, rejection);

  @override
  String toString() => 'MoveRejectedEventProjection($rejection)';
}

/// Typed extension event supplied by a variant's projection mapper (T-33).
final class VariantEventProjection<TEventData>
    extends GameEventProjection<TEventData> {
  const VariantEventProjection(this.data);

  final TEventData data;

  @override
  bool operator ==(Object other) =>
      other is VariantEventProjection<TEventData> && other.data == data;

  @override
  int get hashCode => Object.hash(VariantEventProjection, data);

  @override
  String toString() => 'VariantEventProjection($data)';
}

/// Engine-independent projection of a turn's outcome (T-33).
sealed class GameOutcomeProjection {
  const GameOutcomeProjection();

  @override
  bool operator ==(Object other) => other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class OngoingOutcomeProjection extends GameOutcomeProjection {
  const OngoingOutcomeProjection();

  @override
  String toString() => 'OngoingOutcomeProjection()';
}

final class VictoryOutcomeProjection extends GameOutcomeProjection {
  const VictoryOutcomeProjection({required this.canContinue});

  final bool canContinue;

  @override
  bool operator ==(Object other) =>
      other is VictoryOutcomeProjection && other.canContinue == canContinue;

  @override
  int get hashCode => Object.hash(VictoryOutcomeProjection, canContinue);

  @override
  String toString() => 'VictoryOutcomeProjection(canContinue: $canContinue)';
}

final class DefeatOutcomeProjection extends GameOutcomeProjection {
  const DefeatOutcomeProjection({required this.canRescue});

  final bool canRescue;

  @override
  bool operator ==(Object other) =>
      other is DefeatOutcomeProjection && other.canRescue == canRescue;

  @override
  int get hashCode => Object.hash(DefeatOutcomeProjection, canRescue);

  @override
  String toString() => 'DefeatOutcomeProjection(canRescue: $canRescue)';
}

/// Immutable projection of a move preview while dragging/hovering (T-33).
final class MovePreviewProjection<TPreviewData> {
  const MovePreviewProjection({required this.move, this.rejection});

  final TPreviewData move;
  final RejectionProjection? rejection;

  bool get isValid => rejection == null;

  @override
  bool operator ==(Object other) =>
      other is MovePreviewProjection<TPreviewData> &&
      other.move == move &&
      other.rejection == rejection;

  @override
  int get hashCode => Object.hash(move, rejection);

  @override
  String toString() => 'MovePreviewProjection($move, rejection: $rejection)';
}

/// Engine-independent target kind of a power (T-33, POD-03).
enum PowerTargetProjection { none, cell, twoCells, trayPiece }

/// Engine-independent projection of a power specification (T-33, POD-03).
final class PowerSpecProjection {
  const PowerSpecProjection({required this.id, required this.target});

  final String id;
  final PowerTargetProjection target;

  @override
  bool operator ==(Object other) =>
      other is PowerSpecProjection && other.id == id && other.target == target;

  @override
  int get hashCode => Object.hash(id, target);

  @override
  String toString() => 'PowerSpecProjection($id, $target)';
}

/// Engine-independent projection of the powers available in a game (T-33, POD-03).
final class GamePowersProjection {
  GamePowersProjection({
    required Iterable<PowerSpecProjection> available,
    required Iterable<PowerSpecProjection> rescue,
    required this.used,
    required this.max,
  }) : available = List.unmodifiable(available),
       rescue = List.unmodifiable(rescue);

  final List<PowerSpecProjection> available;
  final List<PowerSpecProjection> rescue;
  final int used;
  final int max;

  @override
  bool operator ==(Object other) =>
      other is GamePowersProjection &&
      other.used == used &&
      other.max == max &&
      _sameSpecs(other.available, available) &&
      _sameSpecs(other.rescue, rescue);

  static bool _sameSpecs(
    List<PowerSpecProjection> a,
    List<PowerSpecProjection> b,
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

/// Immutable projection of a game snapshot, independent of the engine (T-33).
final class GameStateProjection<TCellData, TExtra> {
  const GameStateProjection({
    required this.board,
    required this.score,
    required this.phase,
    required this.actions,
    required this.powersUsed,
    required this.levelId,
    required this.activeTime,
    required this.token,
    required this.extra,
    this.powers,
  });

  final BoardProjection<TCellData> board;
  final int score;
  final GamePhaseProjection phase;
  final GameActionsProjection actions;
  final int powersUsed;
  final String? levelId;
  final Duration? activeTime;
  final int token;
  final TExtra extra;
  final GamePowersProjection? powers;

  @override
  bool operator ==(Object other) =>
      other is GameStateProjection<TCellData, TExtra> &&
      other.board == board &&
      other.score == score &&
      other.phase == phase &&
      other.actions == actions &&
      other.powersUsed == powersUsed &&
      other.levelId == levelId &&
      other.activeTime == activeTime &&
      other.token == token &&
      other.extra == extra &&
      other.powers == powers;

  @override
  int get hashCode => Object.hash(
    board,
    score,
    phase,
    actions,
    powersUsed,
    levelId,
    activeTime,
    token,
    extra,
    powers,
  );
}

/// Immutable projection of a turn result without exposing [MoveResult] (T-33).
final class TurnOutcomeProjection<TCellData, TEventData, TExtra> {
  TurnOutcomeProjection({
    required this.accepted,
    required this.outcome,
    required this.rejection,
    required Iterable<GameEventProjection<TEventData>> events,
    required this.state,
    this.progress,
    this.completedLevelId,
    this.completionFailure,
  }) : events = List.unmodifiable(events);

  final bool accepted;
  final GameOutcomeProjection? outcome;
  final RejectionProjection? rejection;
  final List<GameEventProjection<TEventData>> events;
  final GameStateProjection<TCellData, TExtra> state;
  final VariantProgress? progress;
  final String? completedLevelId;
  final AppFailure? completionFailure;
}

/// Immutable projection of ending a rescue offer (T-33).
final class EndRescueOutcomeProjection<TCellData, TExtra> {
  const EndRescueOutcomeProjection({
    required this.state,
    this.progress,
    this.completedLevelId,
  });

  final GameStateProjection<TCellData, TExtra> state;
  final VariantProgress? progress;
  final String? completedLevelId;
}
