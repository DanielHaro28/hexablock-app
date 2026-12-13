import 'dart:math' as math;

import 'package:flutter/animation.dart';

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_sort/sort_presentation_models.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../board/board_surface.dart';
import '../game/move_timeline.dart';

/// A placed stack dropping onto the board with a landing bounce.
final class PlacingSortStack {
  const PlacingSortStack({
    required this.cell,
    required this.stack,
    required this.dropFactor,
    required this.scaleY,
  });

  final String cell;
  final SortStackVisual stack;
  final double dropFactor;
  final double scaleY;
}

/// A single tile flying from [from] to [to] with a 3D flip and parabolic arc.
final class FlyingSortTile {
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

  final String from;
  final String to;
  final SortTileColorVisual color;
  final int fromLayer;
  final int toLayer;
  final double progress;
  final double arcFactor;
  final double flipAngle;
}

/// A completed block lifting, flashing and shrinking out of the board.
final class ClearingSortGoal {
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

  final String cell;
  final SortTileColorVisual color;
  final int count;
  final int baseLayer;
  final double liftProgress;
  final double scale;
  final double opacity;
  final double flashOpacity;
}

/// Pure temporal timeline for a Hexa Sort turn (SRP: no `Canvas`, no rules,
/// T-35).
final class SortMoveTimeline
    implements
        MoveTimeline<
          String,
          SortStackVisual,
          GameEventViewModel<SortEventVisual>
        > {
  SortMoveTimeline._(
    this._phases, {
    required this.duration,
    required this.cues,
    required this.hasReducedMotionTiming,
  });

  /// Builds a [SortMoveTimeline] from [previousBoard], [currentBoard], and
  /// [events], or returns `null` when nothing animates or events do not match.
  static SortMoveTimeline? of(
    BoardSurface<String, SortStackVisual> previousBoard,
    BoardSurface<String, SortStackVisual> currentBoard,
    List<GameEventViewModel<SortEventVisual>> events, {
    bool reduceMotion = false,
  }) {
    final steps = <(GameEventViewModel<SortEventVisual>, SortEventVisual)>[
      for (final event in events)
        if (event case VariantEventViewModel(:final visual)) (event, visual),
    ];
    if (steps.isEmpty) return null;

    var board = currentBoard;
    final boardsAfter = List<BoardSurface<String, SortStackVisual>>.filled(
      steps.length,
      board,
    );
    for (var i = steps.length - 1; i >= 0; i--) {
      final step = steps[i].$2;
      boardsAfter[i] = board;
      final before = switch (step) {
        SortStackTransferredVisual() => _beforeTransfer(board, step),
        SortGoalCompletedVisual() => _beforeGoal(board, step),
        SortStackPlacedVisual() => _beforePlace(board, step),
        SortStackRemovedVisual() => null,
        SortStacksSwappedVisual(:final firstKey, :final secondKey) =>
          _withCells(board, {
            firstKey: board.cell(secondKey),
            secondKey: board.cell(firstKey),
          }),
        SortStackDiscardedVisual() ||
        SortStackOfferedVisual() ||
        SortCountdownChangedVisual() => board,
      };
      if (before == null) return null;
      board = before;
    }
    if (board != previousBoard) return null;

    final rawPhases = <_RawPhase>[];
    for (var i = 0; i < steps.length; i++) {
      final (eventModel, step) = steps[i];
      final after = boardsAfter[i];
      final before = i == 0 ? board : boardsAfter[i - 1];
      switch (step) {
        case SortStackPlacedVisual():
          rawPhases.add(
            _RawPlacePhase(
              event: eventModel,
              placed: step,
              beforeBoard: before,
              afterBoard: after,
              duration: AppMotion.place,
            ),
          );
        case SortStackTransferredVisual():
          final originBefore = before.cell(step.originKey);
          final destBefore = before.cell(step.destinationKey);
          if (originBefore == null) return null;
          final transferDuration =
              AppMotion.tileInterval * (step.count - 1) + AppMotion.transfer;
          rawPhases.add(
            _RawTransferPhase(
              event: eventModel,
              transfer: step,
              beforeBoard: before,
              afterBoard: after,
              originBeforeHeight: originBefore.height,
              destinationBeforeHeight: destBefore?.height ?? 0,
              duration: transferDuration,
            ),
          );
        case SortGoalCompletedVisual():
          final remainingHeight = after.cell(step.cellKey)?.height ?? 0;
          rawPhases.add(
            _RawGoalPhase(
              event: eventModel,
              goal: step,
              beforeBoard: before,
              afterBoard: after,
              baseLayer: remainingHeight,
              duration: AppMotion.clear,
            ),
          );
        case SortCountdownChangedVisual():
          rawPhases.add(
            _RawNoticePhase(
              event: eventModel,
              notice: step,
              beforeBoard: before,
              afterBoard: after,
              duration: AppMotion.sortModifierNotice,
            ),
          );
        case SortStackDiscardedVisual() ||
            SortStackOfferedVisual() ||
            SortStackRemovedVisual() ||
            SortStacksSwappedVisual():
          break;
      }
    }

    if (rawPhases.isEmpty) return null;
    final hasReducedMotionTiming =
        reduceMotion && rawPhases.any((phase) => phase is _RawNoticePhase);
    final durationPerStill = AppMotion.reducedFade ~/ rawPhases.length;
    Duration durationOf(_RawPhase phase) =>
        hasReducedMotionTiming && phase is! _RawNoticePhase
        ? durationPerStill
        : phase.duration;
    final totalDuration = rawPhases.fold(
      Duration.zero,
      (sum, phase) => sum + durationOf(phase),
    );
    if (totalDuration <= Duration.zero) return null;

    final totalUs = totalDuration.inMicroseconds.toDouble();
    var cursorUs = 0;
    final phases = <_SortPhase>[];
    final cues = <TimelineCue<GameEventViewModel<SortEventVisual>>>[];
    for (final raw in rawPhases) {
      final start = cursorUs / totalUs;
      cursorUs += durationOf(raw).inMicroseconds;
      final end = cursorUs / totalUs;
      phases.add(
        hasReducedMotionTiming && raw is! _RawNoticePhase
            ? _StillPhase(board: raw.afterBoard, start: start, end: end)
            : raw.bake(start, end),
      );
      cues.add(TimelineCue(at: start, event: raw.event));
    }

    return SortMoveTimeline._(
      List<_SortPhase>.unmodifiable(phases),
      duration: totalDuration,
      cues: List<TimelineCue<GameEventViewModel<SortEventVisual>>>.unmodifiable(
        cues,
      ),
      hasReducedMotionTiming: hasReducedMotionTiming,
    );
  }

  @override
  final Duration duration;

  @override
  final List<TimelineCue<GameEventViewModel<SortEventVisual>>> cues;

  final bool hasReducedMotionTiming;
  final List<_SortPhase> _phases;

  _SortPhase _phaseAt(double t) {
    final clamped = t.clamp(0.0, 1.0);
    for (final phase in _phases) {
      if (clamped < phase.end || identical(phase, _phases.last)) {
        return phase;
      }
    }
    return _phases.last;
  }

  @override
  BoardSurface<String, SortStackVisual> boardAt(double t) =>
      _phaseAt(t).boardAt(t);

  @override
  Set<String> hiddenCellsAt(double t) {
    if (t >= 1.0) return const {};
    return _phaseAt(t).hiddenCells;
  }

  PlacingSortStack? placingStackAt(double t) {
    if (t >= 1.0) return null;
    return switch (_phaseAt(t)) {
      final _PlacePhase phase => phase.snapshotAt(t),
      _ => null,
    };
  }

  List<FlyingSortTile> flyingTilesAt(double t) {
    if (t >= 1.0) return const [];
    return switch (_phaseAt(t)) {
      final _TransferPhase phase => phase.flyingAt(t),
      _ => const [],
    };
  }

  ClearingSortGoal? clearingGoalAt(double t) {
    if (t >= 1.0) return null;
    return switch (_phaseAt(t)) {
      final _GoalPhase phase => phase.snapshotAt(t),
      _ => null,
    };
  }

  SortCountdownChangedVisual? noticeAt(double t) => switch (_phaseAt(t)) {
    _NoticePhase(:final notice) when t < 1 => notice,
    _ => null,
  };

  /// Reconstructs the countdowns before the changes still ahead of [t].
  (Map<String, int>, Map<String, int>) countdownsAt(
    SortExtraVisual extra,
    double t,
  ) {
    final wasps = Map<String, int>.of(extra.wasps);
    final covered = Map<String, int>.of(extra.covered);
    for (final cue in cues.reversed) {
      if (cue.at <= t) break;
      if (cue.event case VariantEventViewModel(
        visual: SortCountdownChangedVisual(
          :final cellKey,
          :final kind,
          :final remaining,
        ),
      )) {
        final countdowns = kind == SortCountdownKindVisual.wasp
            ? wasps
            : covered;
        countdowns[cellKey] = remaining + 1;
      }
    }
    return (wasps, covered);
  }

  static BoardSurface<String, SortStackVisual> _withCells(
    BoardSurface<String, SortStackVisual> surface,
    Map<String, SortStackVisual?> updates,
  ) => BoardSurface.fromEntries(
    surface.cells,
    (cell) => updates.containsKey(cell) ? updates[cell] : surface.cell(cell),
  );

  static BoardSurface<String, SortStackVisual>? _beforePlace(
    BoardSurface<String, SortStackVisual> board,
    SortStackPlacedVisual placed,
  ) {
    if (board.cell(placed.cellKey) != placed.stack) return null;
    return _withCells(board, {placed.cellKey: null});
  }

  static BoardSurface<String, SortStackVisual>? _beforeTransfer(
    BoardSurface<String, SortStackVisual> board,
    SortStackTransferredVisual transfer,
  ) {
    final destination =
        board.cell(transfer.destinationKey)?.tiles ??
        const <SortTileColorVisual>[];
    final below = destination.length - transfer.count;
    if (transfer.count <= 0 ||
        below <= 0 ||
        destination.skip(below).any((tile) => tile != transfer.color)) {
      return null;
    }
    return _withCells(board, {
      transfer.destinationKey: _stack(destination.take(below)),
      transfer.originKey: _withBlock(
        board.cell(transfer.originKey),
        transfer.color,
        transfer.count,
      ),
    });
  }

  static BoardSurface<String, SortStackVisual>? _beforeGoal(
    BoardSurface<String, SortStackVisual> board,
    SortGoalCompletedVisual goal,
  ) {
    final left = board.cell(goal.cellKey);
    if (goal.count <= 0 || (left != null && left.topColor == goal.color)) {
      return null;
    }
    return _withCells(board, {
      goal.cellKey: _withBlock(left, goal.color, goal.count),
    });
  }

  static SortStackVisual _withBlock(
    SortStackVisual? stack,
    SortTileColorVisual color,
    int count,
  ) =>
      stack?.withBlockOnTop(color, count) ??
      SortStackVisual(List.filled(count, color));

  static SortStackVisual? _stack(Iterable<SortTileColorVisual> tiles) =>
      tiles.isEmpty ? null : SortStackVisual(tiles);
}

sealed class _RawPhase {
  _RawPhase({
    required this.event,
    required this.beforeBoard,
    required this.afterBoard,
    required this.duration,
  });

  final GameEventViewModel<SortEventVisual> event;
  final BoardSurface<String, SortStackVisual> beforeBoard;
  final BoardSurface<String, SortStackVisual> afterBoard;
  final Duration duration;

  _SortPhase bake(double start, double end);
}

final class _RawPlacePhase extends _RawPhase {
  _RawPlacePhase({
    required super.event,
    required this.placed,
    required super.beforeBoard,
    required super.afterBoard,
    required super.duration,
  });

  final SortStackPlacedVisual placed;

  @override
  _SortPhase bake(double start, double end) => _PlacePhase(
    placed: placed,
    afterBoard: afterBoard,
    start: start,
    end: end,
  );
}

final class _RawTransferPhase extends _RawPhase {
  _RawTransferPhase({
    required super.event,
    required this.transfer,
    required super.beforeBoard,
    required super.afterBoard,
    required this.originBeforeHeight,
    required this.destinationBeforeHeight,
    required super.duration,
  });

  final SortStackTransferredVisual transfer;
  final int originBeforeHeight;
  final int destinationBeforeHeight;

  @override
  _SortPhase bake(double start, double end) => _TransferPhase(
    transfer: transfer,
    beforeBoard: beforeBoard,
    originBeforeHeight: originBeforeHeight,
    destinationBeforeHeight: destinationBeforeHeight,
    duration: duration,
    start: start,
    end: end,
  );
}

final class _RawGoalPhase extends _RawPhase {
  _RawGoalPhase({
    required super.event,
    required this.goal,
    required super.beforeBoard,
    required super.afterBoard,
    required this.baseLayer,
    required super.duration,
  });

  final SortGoalCompletedVisual goal;
  final int baseLayer;

  @override
  _SortPhase bake(double start, double end) => _GoalPhase(
    goal: goal,
    afterBoard: afterBoard,
    baseLayer: baseLayer,
    start: start,
    end: end,
  );
}

final class _RawNoticePhase extends _RawPhase {
  _RawNoticePhase({
    required super.event,
    required this.notice,
    required super.beforeBoard,
    required super.afterBoard,
    required super.duration,
  });

  final SortCountdownChangedVisual notice;

  @override
  _SortPhase bake(double start, double end) =>
      _NoticePhase(notice: notice, board: afterBoard, start: start, end: end);
}

sealed class _SortPhase {
  const _SortPhase({required this.start, required this.end});

  final double start;
  final double end;

  Set<String> get hiddenCells => const {};

  double localT(double t) {
    final span = end - start;
    if (span <= 0) return 1.0;
    return ((t - start) / span).clamp(0.0, 1.0);
  }

  BoardSurface<String, SortStackVisual> boardAt(double t);
}

class _StillPhase extends _SortPhase {
  const _StillPhase({
    required this.board,
    required super.start,
    required super.end,
  });

  final BoardSurface<String, SortStackVisual> board;

  @override
  BoardSurface<String, SortStackVisual> boardAt(double t) => board;
}

final class _NoticePhase extends _StillPhase {
  const _NoticePhase({
    required this.notice,
    required super.board,
    required super.start,
    required super.end,
  });

  final SortCountdownChangedVisual notice;
}

final class _PlacePhase extends _SortPhase {
  _PlacePhase({
    required this.placed,
    required this.afterBoard,
    required super.start,
    required super.end,
  }) : hiddenCells = {placed.cellKey};

  final SortStackPlacedVisual placed;
  final BoardSurface<String, SortStackVisual> afterBoard;

  @override
  final Set<String> hiddenCells;

  @override
  BoardSurface<String, SortStackVisual> boardAt(double t) => afterBoard;

  static const double _dropShare = 0.65;
  static const double _bounceShare = 0.35;

  PlacingSortStack snapshotAt(double t) {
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
      cell: placed.cellKey,
      stack: placed.stack,
      dropFactor: drop,
      scaleY: scaleY,
    );
  }
}

final class _TransferPhase extends _SortPhase {
  _TransferPhase({
    required this.transfer,
    required this.beforeBoard,
    required this.originBeforeHeight,
    required this.destinationBeforeHeight,
    required this.duration,
    required super.start,
    required super.end,
  });

  final SortStackTransferredVisual transfer;
  final BoardSurface<String, SortStackVisual> beforeBoard;
  final int originBeforeHeight;
  final int destinationBeforeHeight;
  final Duration duration;

  (int, int)? _lastKey;
  BoardSurface<String, SortStackVisual>? _lastBoard;

  double get _intervalShare =>
      AppMotion.tileInterval.inMicroseconds / duration.inMicroseconds;

  double get _flightShare =>
      AppMotion.transfer.inMicroseconds / duration.inMicroseconds;

  @override
  BoardSurface<String, SortStackVisual> boardAt(double t) {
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
        beforeBoard.cell(transfer.originKey)?.tiles ??
        const <SortTileColorVisual>[];
    final originRemaining = originTiles.take(
      math.max(0, originTiles.length - launched),
    );
    final destBefore = beforeBoard.cell(transfer.destinationKey);
    final destUpdated = landed == 0
        ? destBefore
        : (destBefore?.withBlockOnTop(transfer.color, landed) ??
              SortStackVisual(List.filled(landed, transfer.color)));

    final updated = SortMoveTimeline._withCells(beforeBoard, {
      transfer.originKey: originRemaining.isEmpty
          ? null
          : SortStackVisual(originRemaining),
      transfer.destinationKey: destUpdated,
    });
    _lastKey = key;
    _lastBoard = updated;
    return updated;
  }

  List<FlyingSortTile> flyingAt(double t) {
    final local = localT(t);
    final flying = <FlyingSortTile>[];
    for (var k = 0; k < transfer.count; k++) {
      final launchT = k * _intervalShare;
      final landT = launchT + _flightShare;
      if (local < launchT - 1e-6 || local >= landT - 1e-6) continue;
      final tileT = ((local - launchT) / _flightShare).clamp(0.0, 1.0);
      final eased = Curves.easeInOutCubic.transform(tileT);
      final arc = math.sin(tileT * math.pi);
      flying.add(
        FlyingSortTile(
          from: transfer.originKey,
          to: transfer.destinationKey,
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

final class _GoalPhase extends _SortPhase {
  const _GoalPhase({
    required this.goal,
    required this.afterBoard,
    required this.baseLayer,
    required super.start,
    required super.end,
  });

  final SortGoalCompletedVisual goal;
  final BoardSurface<String, SortStackVisual> afterBoard;
  final int baseLayer;

  @override
  BoardSurface<String, SortStackVisual> boardAt(double t) => afterBoard;

  static const double _flashPeak = 0.35;
  static const double _flashDecay = 0.65;
  static const double _maxFlashOpacity = 0.55;

  ClearingSortGoal snapshotAt(double t) {
    final local = localT(t);
    final lift = Curves.easeOutCubic.transform(local);
    final scale = (1.0 - Curves.easeInCubic.transform(local)).clamp(0.0, 1.0);
    final opacity = (1.0 - Curves.easeInQuad.transform(local)).clamp(0.0, 1.0);
    final flash = local < _flashPeak
        ? (local / _flashPeak).clamp(0.0, 1.0) * _maxFlashOpacity
        : ((1.0 - local) / _flashDecay).clamp(0.0, 1.0) * _maxFlashOpacity;
    return ClearingSortGoal(
      cell: goal.cellKey,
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
