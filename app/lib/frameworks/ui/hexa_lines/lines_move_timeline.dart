import 'package:flutter/animation.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../board/board_surface.dart';
import '../game/move_timeline.dart';

/// A cell popping onto the board during `PiecePlaced`.
final class PlacingLinesCell<C extends Coord> {
  /// Creates a placing cell snapshot.
  const PlacingLinesCell({
    required this.cell,
    required this.color,
    required this.scale,
  });

  /// Cell being placed.
  final C cell;

  /// Piece color, or `null` if the cell was immediately cleared on the same
  /// turn and had no surviving sibling color.
  final PieceColor? color;

  /// Pop scale (`0.9 -> AppSizes.placePopScale -> 1.0`).
  final double scale;
}

/// A cell leaving the board in a staggered wave during `LinesCleared`.
final class ClearingLinesCell<C extends Coord> {
  /// Creates a clearing cell snapshot.
  const ClearingLinesCell({
    required this.cell,
    required this.color,
    required this.scale,
    required this.opacity,
    required this.glowOpacity,
  });

  /// Cell being cleared.
  final C cell;

  /// Color the cell held before clearing, or `null` for fallback accent.
  final PieceColor? color;

  /// Shrinking scale (`1.0 -> 0.0`).
  final double scale;

  /// Fading opacity (`1.0 -> 0.0`).
  final double opacity;

  /// Highlight glow intensity (`0.0` to `1.0`).
  final double glowOpacity;
}

/// Pure temporal timeline for a Hexa Lines turn (SRP: no `Canvas`).
///
/// Phase 1: Soft pop on [PiecePlaced] ([AppMotion.place]).
/// Phase 2: Staggered wave clear on [LinesCleared] ([AppMotion.clear]) with
/// scale-to-zero, fade, glow and streak highlight when `streak > 1`.
final class LinesMoveTimeline<C extends Coord>
    implements MoveTimeline<C, PieceColor, GameEvent<C>> {
  LinesMoveTimeline._(
    this._placedCells,
    this._placedColor,
    this._clearOrder,
    this._clearColors, {
    required this.previousBoard,
    required this.currentBoard,
    required this.duration,
    required this.placeEnd,
    required this.cues,
    required this.streak,
  });

  /// Builds a [LinesMoveTimeline] from [previousBoard], [state] and [events],
  /// or returns `null` when nothing animates on the board.
  static LinesMoveTimeline<C>? of<C extends Coord>(
    BoardSurface<C, PieceColor> previousBoard,
    LinesState<C> state,
    List<GameEvent<C>> events, {
    LinesState<C>? previousState,
  }) {
    final placed = events.whereType<PiecePlaced<C>>().firstOrNull;
    final cleared = events.whereType<LinesCleared<C>>().firstOrNull;
    if (placed == null && cleared == null) return null;

    final placeDuration = placed != null ? AppMotion.place : Duration.zero;
    final clearDuration = cleared != null ? AppMotion.clear : Duration.zero;
    final total = placeDuration + clearDuration;
    if (total == Duration.zero) return null;

    final placeEnd = placeDuration.inMicroseconds / total.inMicroseconds;
    final cues = <TimelineCue<GameEvent<C>>>[
      if (placed != null) TimelineCue(at: 0, event: placed),
      if (cleared != null) TimelineCue(at: placeEnd, event: cleared),
    ];

    PieceColor? placedColor;
    if (placed != null) {
      for (final cell in placed.cells) {
        if (state.board.cell(cell) case final color?) {
          placedColor = color;
          break;
        }
      }
      if (placedColor == null &&
          previousState != null &&
          placed.trayIndex >= 0 &&
          placed.trayIndex < previousState.tray.length) {
        placedColor = previousState.tray[placed.trayIndex]?.color;
      }
    }

    final clearOrder = <C>[];
    final seen = <C>{};
    if (cleared != null) {
      for (final line in cleared.lines) {
        for (final cell in line) {
          if (cleared.clearedCells.contains(cell) && seen.add(cell)) {
            clearOrder.add(cell);
          }
        }
      }
      for (final cell in cleared.clearedCells) {
        if (seen.add(cell)) clearOrder.add(cell);
      }
    }
    final clearColors = <C, PieceColor?>{
      for (final cell in clearOrder)
        cell: placed?.cells.contains(cell) == true
            ? placedColor
            : previousBoard.cell(cell),
    };

    return LinesMoveTimeline._(
      placed?.cells ?? const {},
      placedColor,
      List<C>.unmodifiable(clearOrder),
      Map<C, PieceColor?>.unmodifiable(clearColors),
      previousBoard: previousBoard,
      currentBoard: BoardSurface.fromEntries(
        state.board.cells,
        state.board.cell,
      ),
      duration: total,
      placeEnd: placeEnd,
      cues: List<TimelineCue<GameEvent<C>>>.unmodifiable(cues),
      streak: cleared?.streak ?? 0,
    );
  }

  /// Board state before the turn.
  final BoardSurface<C, PieceColor> previousBoard;

  /// Board state after the turn.
  final BoardSurface<C, PieceColor> currentBoard;

  @override
  final Duration duration;

  /// Normalized end of Phase 1 (piece placement pop).
  final double placeEnd;

  @override
  final List<TimelineCue<GameEvent<C>>> cues;

  /// Streak count reported by [LinesCleared], or `0` if no line was cleared.
  final int streak;

  /// Whether cleared lines should render with enhanced streak highlight.
  bool get hasStreakHighlight => streak > 1;

  final Set<C> _placedCells;
  final PieceColor? _placedColor;
  final List<C> _clearOrder;
  final Map<C, PieceColor?> _clearColors;

  @override
  BoardSurface<C, PieceColor> boardAt(double t) =>
      t < placeEnd ? previousBoard : currentBoard;

  @override
  Set<C> hiddenCellsAt(double t) => t < placeEnd ? _placedCells : const {};

  /// Placing cells with soft pop scale during Phase 1.
  List<PlacingLinesCell<C>> placingCellsAt(double t) {
    if (placeEnd <= 0 || t >= placeEnd || _placedCells.isEmpty) {
      return const [];
    }
    final local = (t / placeEnd).clamp(0.0, 1.0);
    final double scale;
    if (local < 0.55) {
      final up = Curves.easeOutBack.transform((local / 0.55).clamp(0.0, 1.0));
      scale = 0.88 + (AppSizes.placePopScale - 0.88) * up.clamp(0.0, 1.08);
    } else {
      final down = Curves.easeOutCubic.transform(
        ((local - 0.55) / 0.45).clamp(0.0, 1.0),
      );
      scale = AppSizes.placePopScale + (1 - AppSizes.placePopScale) * down;
    }
    return [
      for (final cell in _placedCells)
        PlacingLinesCell(
          cell: cell,
          color: currentBoard.cell(cell) ?? _placedColor,
          scale: scale,
        ),
    ];
  }

  /// Clearing cells in staggered wave order during Phase 2.
  List<ClearingLinesCell<C>> clearingCellsAt(double t) {
    if (placeEnd >= 1 || t < placeEnd || _clearOrder.isEmpty) {
      return const [];
    }
    final phaseT = ((t - placeEnd) / (1 - placeEnd)).clamp(0.0, 1.0);
    final count = _clearOrder.length;
    const staggerShare = 0.45;
    const cellSpan = 1 - staggerShare;
    return [
      for (var i = 0; i < count; i++)
        _clearingCell(_clearOrder[i], i, count, phaseT, staggerShare, cellSpan),
    ];
  }

  ClearingLinesCell<C> _clearingCell(
    C cell,
    int index,
    int count,
    double phaseT,
    double staggerShare,
    double cellSpan,
  ) {
    final start = count <= 1 ? 0.0 : (index / (count - 1)) * staggerShare;
    final local = ((phaseT - start) / cellSpan).clamp(0.0, 1.0);
    final eased = Curves.easeInCubic.transform(local);
    final scale = (1 - eased).clamp(0.0, 1.0);
    final opacity = (1 - Curves.easeOut.transform(local)).clamp(0.0, 1.0);
    final baseGlow = hasStreakHighlight ? 0.7 : 0.45;
    final glow = (local < 0.4 ? (local / 0.4) : (1 - local) / 0.6).clamp(
      0.0,
      1.0,
    );
    return ClearingLinesCell(
      cell: cell,
      color: _clearColors[cell],
      scale: scale,
      opacity: opacity,
      glowOpacity: glow * baseGlow,
    );
  }
}
