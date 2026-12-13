import 'package:flutter/animation.dart';

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../board/board_surface.dart';
import '../game/move_timeline.dart';

/// A cell popping onto the board during `LinesPiecePlacedVisual`.
final class PlacingLinesCell {
  /// Creates a placing cell snapshot.
  const PlacingLinesCell({
    required this.cell,
    required this.color,
    required this.scale,
  });

  /// Cell key being placed.
  final String cell;

  /// Piece color, or `null` if the cell was immediately cleared on the same
  /// turn and had no surviving sibling color.
  final LinesColorVisual? color;

  /// Pop scale (`0.88 -> AppSizes.placePopScale -> 1.0`).
  final double scale;
}

/// A cell leaving the board in a staggered wave during `LinesLinesClearedVisual`.
final class ClearingLinesCell {
  /// Creates a clearing cell snapshot.
  const ClearingLinesCell({
    required this.cell,
    required this.color,
    required this.scale,
    required this.opacity,
    required this.glowOpacity,
  });

  /// Cell key being cleared.
  final String cell;

  /// Color the cell held before clearing, or `null` for fallback accent.
  final LinesColorVisual? color;

  /// Shrinking scale (`1.0 -> 0.0`).
  final double scale;

  /// Fading opacity (`1.0 -> 0.0`).
  final double opacity;

  /// Highlight glow intensity (`0.0` to `1.0`).
  final double glowOpacity;
}

/// Pure temporal timeline for a Hexa Lines turn (SRP: no `Canvas`, T-35).
final class LinesMoveTimeline
    implements
        MoveTimeline<
          String,
          LinesColorVisual,
          GameEventViewModel<LinesEventVisual>
        > {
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

  /// Builds a [LinesMoveTimeline] from [previousBoard], [currentBoard], and
  /// [events], or returns `null` when nothing animates on the board.
  static LinesMoveTimeline? of(
    BoardSurface<String, LinesColorVisual> previousBoard,
    BoardSurface<String, LinesColorVisual> currentBoard,
    List<GameEventViewModel<LinesEventVisual>> events, {
    LinesExtraVisual? previousExtra,
  }) {
    GameEventViewModel<LinesEventVisual>? placedEvent;
    LinesPiecePlacedVisual? placed;
    GameEventViewModel<LinesEventVisual>? clearedEvent;
    LinesLinesClearedVisual? cleared;
    for (final event in events) {
      if (event case VariantEventViewModel(:final visual)) {
        if (visual is LinesPiecePlacedVisual && placed == null) {
          placedEvent = event;
          placed = visual;
        } else if (visual is LinesLinesClearedVisual && cleared == null) {
          clearedEvent = event;
          cleared = visual;
        }
      }
    }
    if (placed == null && cleared == null) return null;

    final placeDuration = placed != null ? AppMotion.place : Duration.zero;
    final clearDuration = cleared != null ? AppMotion.clear : Duration.zero;
    final total = placeDuration + clearDuration;
    if (total == Duration.zero) return null;

    final placeEnd = placeDuration.inMicroseconds / total.inMicroseconds;
    final cues = <TimelineCue<GameEventViewModel<LinesEventVisual>>>[
      if (placedEvent != null) TimelineCue(at: 0, event: placedEvent),
      if (clearedEvent != null) TimelineCue(at: placeEnd, event: clearedEvent),
    ];

    LinesColorVisual? placedColor;
    if (placed != null) {
      for (final cell in placed.cells) {
        if (currentBoard.cell(cell) case final color?) {
          placedColor = color;
          break;
        }
      }
      if (placedColor == null &&
          previousExtra != null &&
          placed.trayIndex >= 0 &&
          placed.trayIndex < previousExtra.tray.length) {
        placedColor = previousExtra.tray[placed.trayIndex]?.color;
      }
    }

    final clearOrder = <String>[];
    final seen = <String>{};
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
    final clearColors = <String, LinesColorVisual?>{
      for (final cell in clearOrder)
        cell: placed?.cells.contains(cell) == true
            ? placedColor
            : previousBoard.cell(cell),
    };

    return LinesMoveTimeline._(
      placed?.cells ?? const {},
      placedColor,
      List<String>.unmodifiable(clearOrder),
      Map<String, LinesColorVisual?>.unmodifiable(clearColors),
      previousBoard: previousBoard,
      currentBoard: currentBoard,
      duration: total,
      placeEnd: placeEnd,
      cues:
          List<TimelineCue<GameEventViewModel<LinesEventVisual>>>.unmodifiable(
            cues,
          ),
      streak: cleared?.streak ?? 0,
    );
  }

  /// Board state before the turn.
  final BoardSurface<String, LinesColorVisual> previousBoard;

  /// Board state after the turn.
  final BoardSurface<String, LinesColorVisual> currentBoard;

  @override
  final Duration duration;

  /// Normalized end of Phase 1 (piece placement pop).
  final double placeEnd;

  @override
  final List<TimelineCue<GameEventViewModel<LinesEventVisual>>> cues;

  /// Streak count reported by [LinesLinesClearedVisual], or `0` if no line
  /// was cleared.
  final int streak;

  /// Whether cleared lines should render with enhanced streak highlight.
  bool get hasStreakHighlight => streak > 1;

  final Set<String> _placedCells;
  final LinesColorVisual? _placedColor;
  final List<String> _clearOrder;
  final Map<String, LinesColorVisual?> _clearColors;

  @override
  BoardSurface<String, LinesColorVisual> boardAt(double t) =>
      t < placeEnd ? previousBoard : currentBoard;

  @override
  Set<String> hiddenCellsAt(double t) => t < placeEnd ? _placedCells : const {};

  /// Placing cells with soft pop scale during Phase 1.
  List<PlacingLinesCell> placingCellsAt(double t) {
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
  List<ClearingLinesCell> clearingCellsAt(double t) {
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

  ClearingLinesCell _clearingCell(
    String cell,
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
