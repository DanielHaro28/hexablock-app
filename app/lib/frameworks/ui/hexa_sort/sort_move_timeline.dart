import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../board/board_surface.dart';
import '../game/move_timeline.dart';

/// A placed stack dropping onto the board with a landing bounce.
final class PlacingSortStack<C extends Coord> {
  /// Creates a placing stack snapshot.
  const PlacingSortStack({
    required this.cell,
    required this.stack,
    required this.dropFactor,
    required this.scaleY,
  });

  /// Target cell where the stack is placed.
  final C cell;

  /// Stack being placed.
  final ColorStack stack;

  /// Remaining vertical drop factor (`1.0` at start -> `0.0` at rest).
  final double dropFactor;

  /// Vertical squash/bounce scale around `1.0`.
  final double scaleY;
}

/// A single tile flying from [from] to [to] with a 3D flip and parabolic arc.
final class FlyingSortTile<C extends Coord> {
  /// Creates a flying tile snapshot.
  const FlyingSortTile({
    required this.from,
    required this.to,
    required this.color,
    required this.fromLayer,
    required this.toLayer,
    required this.progress,
    required this.arcFactor,
    required this.flipAngle,
  });

  /// Origin cell.
  final C from;

  /// Destination cell.
  final C to;

  /// Tile color.
  final TileColor color;

  /// Zero-based layer index on [from] when launched.
  final int fromLayer;

  /// Zero-based layer index on [to] when landing.
  final int toLayer;

  /// Eased horizontal progress from [from] to [to] (`0.0` to `1.0`).
  final double progress;

  /// Normalized parabolic arc height (`0.0` at ends -> `1.0` at apex).
  final double arcFactor;

  /// Flip rotation angle in radians (`0.0` to `math.pi`).
  final double flipAngle;
}

/// A completed block lifting, flashing and shrinking out of the board.
final class ClearingSortGoal<C extends Coord> {
  /// Creates a clearing goal block snapshot.
  const ClearingSortGoal({
    required this.cell,
    required this.color,
    required this.count,
    required this.baseLayer,
    required this.liftProgress,
    required this.scale,
    required this.opacity,
    required this.flashOpacity,
  });

  /// Cell where the block reached 10+ tiles.
  final C cell;

  /// Color of the completed block.
  final TileColor color;

  /// Number of tiles in the completed block.
  final int count;

  /// Layer index below the completed block (remaining tiles height).
  final int baseLayer;

  /// Upward lift progress (`0.0` to `1.0`).
  final double liftProgress;

  /// Shrinking scale (`1.0` to `0.0`).
  final double scale;

  /// Fading opacity (`1.0` to `0.0`).
  final double opacity;

  /// Highlight flash opacity (`0.0` to `1.0`).
  final double flashOpacity;
}

/// Pure temporal timeline for a Hexa Sort turn (SRP: no `Canvas`, no rules).
///
/// Reconstructs intermediate boards backwards from [state.board] and [events],
/// then sequences:
/// 1. [StackPlaced] — drop + subtle landing bounce ([AppMotion.place]).
/// 2. [StackTransferred] — staggered tile-by-tile flight with real layer
///    heights (`fromLayer` -> `toLayer`) and 180° flip.
/// 3. [GoalCompleted] — lift, flash and shrink ([AppMotion.clear]).
final class SortMoveTimeline<C extends Coord>
    implements MoveTimeline<C, ColorStack, GameEvent<C>> {
  SortMoveTimeline._(
    this._phases, {
    required this.duration,
    required this.cues,
    required this.hasReducedMotionTiming,
  });

  /// Builds a [SortMoveTimeline] from [previousBoard], [state] and [events],
  /// or returns `null` when nothing animates or events do not match the board.
  static SortMoveTimeline<C>? of<C extends Coord>(
    BoardSurface<C, ColorStack> previousBoard,
    SortState<C> state,
    List<GameEvent<C>> events, {
    bool reduceMotion = false,
  }) {
    final steps = events.whereType<SortEvent<C>>().toList();
    if (steps.isEmpty) return null;

    // Reconstruct boards backwards from the final board to validate consistency.
    var board = state.board;
    final boardsAfter = List<Board<C, ColorStack>>.filled(steps.length, board);
    for (var i = steps.length - 1; i >= 0; i--) {
      final step = steps[i];
      boardsAfter[i] = board;
      final before = switch (step) {
        StackTransferred<C>() => _beforeTransfer(board, step),
        GoalCompleted<C>() => _beforeGoal(board, step),
        StackPlaced<C>() => _beforePlace(board, step),
        StackRemoved<C>() => null,
        StacksSwapped<C>(:final first, :final second) => board.withCells({
          first: board.cell(second),
          second: board.cell(first),
        }),
        StackOffered<C>() ||
        StackDiscarded<C>() ||
        SortCountdownChanged<C>() => board,
      };
      if (before == null) return null;
      board = before;
    }
    if (!_matchesSurface(board, previousBoard)) return null;

    final rawPhases = <_RawPhase<C>>[];
    for (var i = 0; i < steps.length; i++) {
      final step = steps[i];
      final after = boardsAfter[i];
      final before = i == 0 ? board : boardsAfter[i - 1];
      switch (step) {
        case StackPlaced<C>():
          rawPhases.add(
            _RawPlacePhase(
              event: step,
              beforeBoard: before,
              afterBoard: after,
              duration: AppMotion.place,
            ),
          );
        case StackTransferred<C>():
          final originBefore = before.cell(step.origin);
          final destBefore = before.cell(step.destination);
          if (originBefore == null) return null;
          final transferDuration =
              AppMotion.tileInterval * (step.count - 1) + AppMotion.transfer;
          rawPhases.add(
            _RawTransferPhase(
              event: step,
              beforeBoard: before,
              afterBoard: after,
              originBeforeHeight: originBefore.height,
              destinationBeforeHeight: destBefore?.height ?? 0,
              duration: transferDuration,
            ),
          );
        case GoalCompleted<C>():
          final remainingHeight = after.cell(step.cell)?.height ?? 0;
          rawPhases.add(
            _RawGoalPhase(
              event: step,
              beforeBoard: before,
              afterBoard: after,
              baseLayer: remainingHeight,
              duration: AppMotion.clear,
            ),
          );
        case SortCountdownChanged<C>():
          rawPhases.add(
            _RawNoticePhase(
              event: step,
              beforeBoard: before,
              afterBoard: after,
              duration: AppMotion.sortModifierNotice,
            ),
          );
        case StackOffered<C>() ||
            StackDiscarded<C>() ||
            StackRemoved<C>() ||
            StacksSwapped<C>():
          break;
      }
    }

    if (rawPhases.isEmpty) return null;
    final hasReducedMotionTiming =
        reduceMotion && rawPhases.any((phase) => phase is _RawNoticePhase<C>);
    final durationPerStill = AppMotion.reducedFade ~/ rawPhases.length;
    Duration durationOf(_RawPhase<C> phase) =>
        hasReducedMotionTiming && phase is! _RawNoticePhase<C>
        ? durationPerStill
        : phase.duration;
    final totalDuration = rawPhases.fold(
      Duration.zero,
      (sum, phase) => sum + durationOf(phase),
    );
    if (totalDuration <= Duration.zero) return null;

    final totalUs = totalDuration.inMicroseconds.toDouble();
    var cursorUs = 0;
    final phases = <_SortPhase<C>>[];
    final cues = <TimelineCue<GameEvent<C>>>[];
    for (final raw in rawPhases) {
      final start = cursorUs / totalUs;
      cursorUs += durationOf(raw).inMicroseconds;
      final end = cursorUs / totalUs;
      phases.add(
        hasReducedMotionTiming && raw is! _RawNoticePhase<C>
            ? _StillPhase(board: raw.afterBoard, start: start, end: end)
            : raw.bake(start, end),
      );
      cues.add(TimelineCue(at: start, event: raw.event));
    }

    return SortMoveTimeline._(
      List<_SortPhase<C>>.unmodifiable(phases),
      duration: totalDuration,
      cues: List<TimelineCue<GameEvent<C>>>.unmodifiable(cues),
      hasReducedMotionTiming: hasReducedMotionTiming,
    );
  }

  static bool _matchesSurface<C extends Coord>(
    Board<C, ColorStack> board,
    BoardSurface<C, ColorStack> surface,
  ) {
    final cells = board.cells.toList();
    if (cells.length != surface.cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      final cell = cells[i];
      if (surface.cells[i] != cell || surface.cell(cell) != board.cell(cell)) {
        return false;
      }
    }
    return true;
  }

  @override
  final Duration duration;

  @override
  final List<TimelineCue<GameEvent<C>>> cues;

  /// The cascade has no moving stacks, while notices retain their duration.
  final bool hasReducedMotionTiming;

  final List<_SortPhase<C>> _phases;

  _SortPhase<C> _phaseAt(double t) {
    final clamped = t.clamp(0.0, 1.0);
    for (final phase in _phases) {
      if (clamped < phase.end || identical(phase, _phases.last)) {
        return phase;
      }
    }
    return _phases.last;
  }

  /// Domain board at progress [t], for variant modifier layers.
  Board<C, ColorStack> domainBoardAt(double t) => _phaseAt(t).boardAt(t);

  @override
  BoardSurface<C, ColorStack> boardAt(double t) {
    final board = domainBoardAt(t);
    return BoardSurface.fromEntries(board.cells, board.cell);
  }

  @override
  Set<C> hiddenCellsAt(double t) {
    if (t >= 1.0) return const {};
    return _phaseAt(t).hiddenCells;
  }

  /// Placing stack snapshot if [t] is inside a [StackPlaced] phase.
  PlacingSortStack<C>? placingStackAt(double t) {
    if (t >= 1.0) return null;
    return switch (_phaseAt(t)) {
      final _PlacePhase<C> phase => phase.snapshotAt(t),
      _ => null,
    };
  }

  /// Active flying tiles if [t] is inside a [StackTransferred] phase.
  List<FlyingSortTile<C>> flyingTilesAt(double t) {
    if (t >= 1.0) return const [];
    return switch (_phaseAt(t)) {
      final _TransferPhase<C> phase => phase.flyingAt(t),
      _ => const [],
    };
  }

  /// Active clearing goal block if [t] is inside a [GoalCompleted] phase.
  ClearingSortGoal<C>? clearingGoalAt(double t) {
    if (t >= 1.0) return null;
    return switch (_phaseAt(t)) {
      final _GoalPhase<C> phase => phase.snapshotAt(t),
      _ => null,
    };
  }

  /// The countdown notice after its goal animation has completed.
  SortCountdownChanged<C>? noticeAt(double t) => switch (_phaseAt(t)) {
    _NoticePhase<C>(:final notice) when t < 1 => notice,
    _ => null,
  };

  /// Reconstructs the countdowns before the changes still ahead of [t].
  (Map<C, int>, Map<C, int>) countdownsAt(SortState<C> state, double t) {
    final wasps = Map<C, int>.of(state.wasps);
    final covered = Map<C, int>.of(state.covered);
    for (final cue in cues.reversed) {
      if (cue.at <= t) break;
      if (cue.event case SortCountdownChanged<C>(
        :final cell,
        :final kind,
        :final remaining,
      )) {
        final countdowns = kind == SortCountdownKind.wasp ? wasps : covered;
        countdowns[cell] = remaining + 1;
      }
    }
    return (wasps, covered);
  }

  static Board<C, ColorStack>? _beforePlace<C extends Coord>(
    Board<C, ColorStack> board,
    StackPlaced<C> placed,
  ) {
    if (board.cell(placed.cell) != placed.stack) return null;
    return board.withCells({placed.cell: null});
  }

  static Board<C, ColorStack>? _beforeTransfer<C extends Coord>(
    Board<C, ColorStack> board,
    StackTransferred<C> transfer,
  ) {
    final destination =
        board.cell(transfer.destination)?.tiles ?? const <TileColor>[];
    final below = destination.length - transfer.count;
    if (transfer.count <= 0 ||
        below <= 0 ||
        destination.skip(below).any((tile) => tile != transfer.color)) {
      return null;
    }
    return board.withCells({
      transfer.destination: _stack(destination.take(below)),
      transfer.origin: _withBlock(
        board.cell(transfer.origin),
        transfer.color,
        transfer.count,
      ),
    });
  }

  static Board<C, ColorStack>? _beforeGoal<C extends Coord>(
    Board<C, ColorStack> board,
    GoalCompleted<C> goal,
  ) {
    final left = board.cell(goal.cell);
    if (goal.count <= 0 || left?.topColor == goal.color) return null;
    return board.withCells({
      goal.cell: _withBlock(left, goal.color, goal.count),
    });
  }

  static ColorStack _withBlock(ColorStack? stack, TileColor color, int count) =>
      stack?.withBlockOnTop(color, count) ??
      ColorStack(List.filled(count, color));

  static ColorStack? _stack(Iterable<TileColor> tiles) =>
      tiles.isEmpty ? null : ColorStack(tiles);
}

sealed class _RawPhase<C extends Coord> {
  _RawPhase({
    required this.event,
    required this.beforeBoard,
    required this.afterBoard,
    required this.duration,
  });

  final SortEvent<C> event;
  final Board<C, ColorStack> beforeBoard;
  final Board<C, ColorStack> afterBoard;
  final Duration duration;

  _SortPhase<C> bake(double start, double end);
}

final class _RawPlacePhase<C extends Coord> extends _RawPhase<C> {
  _RawPlacePhase({
    required StackPlaced<C> super.event,
    required super.beforeBoard,
    required super.afterBoard,
    required super.duration,
  }) : placed = event;

  final StackPlaced<C> placed;

  @override
  _SortPhase<C> bake(double start, double end) => _PlacePhase(
    placed: placed,
    afterBoard: afterBoard,
    start: start,
    end: end,
  );
}

final class _RawTransferPhase<C extends Coord> extends _RawPhase<C> {
  _RawTransferPhase({
    required StackTransferred<C> super.event,
    required super.beforeBoard,
    required super.afterBoard,
    required this.originBeforeHeight,
    required this.destinationBeforeHeight,
    required super.duration,
  }) : transfer = event;

  final StackTransferred<C> transfer;
  final int originBeforeHeight;
  final int destinationBeforeHeight;

  @override
  _SortPhase<C> bake(double start, double end) => _TransferPhase(
    transfer: transfer,
    beforeBoard: beforeBoard,
    originBeforeHeight: originBeforeHeight,
    destinationBeforeHeight: destinationBeforeHeight,
    duration: duration,
    start: start,
    end: end,
  );
}

final class _RawGoalPhase<C extends Coord> extends _RawPhase<C> {
  _RawGoalPhase({
    required GoalCompleted<C> super.event,
    required super.beforeBoard,
    required super.afterBoard,
    required this.baseLayer,
    required super.duration,
  }) : goal = event;

  final GoalCompleted<C> goal;
  final int baseLayer;

  @override
  _SortPhase<C> bake(double start, double end) => _GoalPhase(
    goal: goal,
    afterBoard: afterBoard,
    baseLayer: baseLayer,
    start: start,
    end: end,
  );
}

final class _RawNoticePhase<C extends Coord> extends _RawPhase<C> {
  _RawNoticePhase({
    required SortCountdownChanged<C> super.event,
    required super.beforeBoard,
    required super.afterBoard,
    required super.duration,
  }) : notice = event;

  final SortCountdownChanged<C> notice;

  @override
  _SortPhase<C> bake(double start, double end) =>
      _NoticePhase(notice: notice, board: afterBoard, start: start, end: end);
}

sealed class _SortPhase<C extends Coord> {
  const _SortPhase({required this.start, required this.end});

  final double start;
  final double end;

  Set<C> get hiddenCells => const {};

  double localT(double t) {
    final span = end - start;
    if (span <= 0) return 1.0;
    return ((t - start) / span).clamp(0.0, 1.0);
  }

  Board<C, ColorStack> boardAt(double t);
}

class _StillPhase<C extends Coord> extends _SortPhase<C> {
  const _StillPhase({
    required this.board,
    required super.start,
    required super.end,
  });

  final Board<C, ColorStack> board;

  @override
  Board<C, ColorStack> boardAt(double t) => board;
}

final class _NoticePhase<C extends Coord> extends _StillPhase<C> {
  const _NoticePhase({
    required this.notice,
    required super.board,
    required super.start,
    required super.end,
  });

  final SortCountdownChanged<C> notice;
}

final class _PlacePhase<C extends Coord> extends _SortPhase<C> {
  _PlacePhase({
    required this.placed,
    required this.afterBoard,
    required super.start,
    required super.end,
  }) : hiddenCells = {placed.cell};

  final StackPlaced<C> placed;
  final Board<C, ColorStack> afterBoard;

  @override
  final Set<C> hiddenCells;

  @override
  Board<C, ColorStack> boardAt(double t) => afterBoard;

  static const double _dropShare = 0.65;
  static const double _bounceShare = 0.35;

  PlacingSortStack<C> snapshotAt(double t) {
    final local = localT(t);
    final double drop;
    final double scaleY;
    if (local < _dropShare) {
      final dropT = Curves.easeInCubic.transform(
        (local / _dropShare).clamp(0.0, 1.0),
      );
      drop = 1.0 - dropT;
      scaleY = 1.0;
    } else {
      drop = 0.0;
      final bounceT = ((local - _dropShare) / _bounceShare).clamp(0.0, 1.0);
      final pulse = math.sin(bounceT * math.pi);
      scaleY = 1.0 - AppSizes.sortLandingSquash * pulse;
    }
    return PlacingSortStack(
      cell: placed.cell,
      stack: placed.stack,
      dropFactor: drop,
      scaleY: scaleY,
    );
  }
}

final class _TransferPhase<C extends Coord> extends _SortPhase<C> {
  _TransferPhase({
    required this.transfer,
    required this.beforeBoard,
    required this.originBeforeHeight,
    required this.destinationBeforeHeight,
    required this.duration,
    required super.start,
    required super.end,
  });

  final StackTransferred<C> transfer;
  final Board<C, ColorStack> beforeBoard;
  final int originBeforeHeight;
  final int destinationBeforeHeight;
  final Duration duration;

  (int, int)? _lastKey;
  Board<C, ColorStack>? _lastBoard;

  double get _intervalShare =>
      AppMotion.tileInterval.inMicroseconds / duration.inMicroseconds;

  double get _flightShare =>
      AppMotion.transfer.inMicroseconds / duration.inMicroseconds;

  @override
  Board<C, ColorStack> boardAt(double t) {
    final local = localT(t);
    var launched = 0;
    var landed = 0;
    for (var k = 0; k < transfer.count; k++) {
      final launchT = k * _intervalShare;
      final landT = launchT + _flightShare;
      if (local >= launchT - 1e-6) launched++;
      if (local >= landT - 1e-6) landed++;
    }
    final key = (launched, landed);
    if (_lastKey == key && _lastBoard != null) return _lastBoard!;

    final originTiles =
        beforeBoard.cell(transfer.origin)?.tiles ?? const <TileColor>[];
    final originRemaining = originTiles.take(
      math.max(0, originTiles.length - launched),
    );
    final destBefore = beforeBoard.cell(transfer.destination);
    final destUpdated = landed == 0
        ? destBefore
        : (destBefore?.withBlockOnTop(transfer.color, landed) ??
              ColorStack(List.filled(landed, transfer.color)));

    final updated = beforeBoard.withCells({
      transfer.origin: originRemaining.isEmpty
          ? null
          : ColorStack(originRemaining),
      transfer.destination: destUpdated,
    });
    _lastKey = key;
    _lastBoard = updated;
    return updated;
  }

  List<FlyingSortTile<C>> flyingAt(double t) {
    final local = localT(t);
    final flying = <FlyingSortTile<C>>[];
    for (var k = 0; k < transfer.count; k++) {
      final launchT = k * _intervalShare;
      final landT = launchT + _flightShare;
      if (local < launchT - 1e-6 || local >= landT - 1e-6) continue;
      final tileT = ((local - launchT) / _flightShare).clamp(0.0, 1.0);
      final eased = Curves.easeInOutCubic.transform(tileT);
      final arc = math.sin(tileT * math.pi);
      flying.add(
        FlyingSortTile(
          from: transfer.origin,
          to: transfer.destination,
          color: transfer.color,
          fromLayer: originBeforeHeight - 1 - k,
          toLayer: destinationBeforeHeight + k,
          progress: eased,
          arcFactor: arc,
          flipAngle: eased * math.pi,
        ),
      );
    }
    return flying;
  }
}

final class _GoalPhase<C extends Coord> extends _SortPhase<C> {
  const _GoalPhase({
    required this.goal,
    required this.afterBoard,
    required this.baseLayer,
    required super.start,
    required super.end,
  });

  final GoalCompleted<C> goal;
  final Board<C, ColorStack> afterBoard;
  final int baseLayer;

  @override
  Board<C, ColorStack> boardAt(double t) => afterBoard;

  static const double _flashPeak = 0.35;
  static const double _flashDecay = 0.65;
  static const double _maxFlashOpacity = 0.55;

  ClearingSortGoal<C> snapshotAt(double t) {
    final local = localT(t);
    final lift = Curves.easeOutCubic.transform(local);
    final scale = (1.0 - Curves.easeInCubic.transform(local)).clamp(0.0, 1.0);
    final opacity = (1.0 - Curves.easeInQuad.transform(local)).clamp(0.0, 1.0);
    final flash = local < _flashPeak
        ? (local / _flashPeak).clamp(0.0, 1.0) * _maxFlashOpacity
        : ((1.0 - local) / _flashDecay).clamp(0.0, 1.0) * _maxFlashOpacity;
    return ClearingSortGoal(
      cell: goal.cell,
      color: goal.color,
      count: goal.count,
      baseLayer: baseLayer,
      liftProgress: lift,
      scale: scale,
      opacity: opacity,
      flashOpacity: flash,
    );
  }
}
