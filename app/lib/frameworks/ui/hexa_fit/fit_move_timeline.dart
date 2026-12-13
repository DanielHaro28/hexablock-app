import 'package:flutter/animation.dart';

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../board/board_surface.dart';
import '../game/move_timeline.dart';

/// A cell snapping onto the Hexa Fit figure with a light bounce.
final class SnappingFitCell {
  /// Creates a snapping cell snapshot.
  const SnappingFitCell({
    required this.cell,
    required this.piece,
    required this.scale,
  });

  /// Cell key covered by the placed piece.
  final String cell;

  /// Placed piece identifier.
  final int piece;

  /// Snap bounce scale (`0.9 -> AppSizes.placePopScale -> 1.0`).
  final double scale;
}

/// Pure temporal timeline for a Hexa Fit turn (SRP: no `Canvas`, T-35).
final class FitMoveTimeline
    implements MoveTimeline<String, int, GameEventViewModel<FitEventVisual>> {
  FitMoveTimeline._(
    this._placedPiece,
    this._placedCells, {
    required this.currentBoard,
    required this.duration,
    required this.placeEnd,
    required this.hasVictoryWave,
    required this.cues,
  });

  /// Builds a [FitMoveTimeline] from [currentBoard] and [events], or returns
  /// `null` when no piece was placed or moved.
  static FitMoveTimeline? of(
    BoardSurface<String, int> currentBoard,
    List<GameEventViewModel<FitEventVisual>> events,
  ) {
    GameEventViewModel<FitEventVisual>? primaryEvent;
    int? piece;
    Set<String>? cells;
    GameEventViewModel<FitEventVisual>? won;

    for (final event in events) {
      if (primaryEvent == null) {
        if (event case VariantEventViewModel(
          visual: FitPiecePlacedVisual(:final pieceId, cells: final placed),
        )) {
          primaryEvent = event;
          piece = pieceId;
          cells = placed;
        } else if (event case VariantEventViewModel(
          visual: FitPieceMovedVisual(:final pieceId, to: final movedTo),
        )) {
          primaryEvent = event;
          piece = pieceId;
          cells = movedTo;
        }
      }
      if (won == null &&
          event is PhaseChangedViewModel<FitEventVisual> &&
          event.to is VictoryViewModel) {
        won = event;
      }
    }

    if (primaryEvent == null || piece == null || cells == null) return null;

    final hasWave = won != null;
    final placeDuration = AppMotion.place;
    final waveDuration = hasWave ? AppMotion.victoryWave : Duration.zero;
    final total = placeDuration + waveDuration;
    final placeEnd = placeDuration.inMicroseconds / total.inMicroseconds;

    final cues = <TimelineCue<GameEventViewModel<FitEventVisual>>>[
      TimelineCue(at: 0, event: primaryEvent),
      if (won != null) TimelineCue(at: placeEnd, event: won),
    ];

    return FitMoveTimeline._(
      piece,
      cells,
      currentBoard: currentBoard,
      duration: total,
      placeEnd: placeEnd,
      hasVictoryWave: hasWave,
      cues: List<TimelineCue<GameEventViewModel<FitEventVisual>>>.unmodifiable(
        cues,
      ),
    );
  }

  /// Board state after the turn.
  final BoardSurface<String, int> currentBoard;

  @override
  final Duration duration;

  /// Normalized end of Phase 1 (snap).
  final double placeEnd;

  /// Whether Phase 2 plays a completion shimmer wave across the figure.
  final bool hasVictoryWave;

  @override
  final List<TimelineCue<GameEventViewModel<FitEventVisual>>> cues;

  final int _placedPiece;
  final Set<String> _placedCells;

  @override
  BoardSurface<String, int> boardAt(double t) => currentBoard;

  @override
  Set<String> hiddenCellsAt(double t) => t < placeEnd ? _placedCells : const {};

  /// Snapping cells during Phase 1 (empty outside Phase 1).
  List<SnappingFitCell> snappingCellsAt(double t) {
    if (placeEnd <= 0 || t >= placeEnd) return const [];
    final local = (t / placeEnd).clamp(0.0, 1.0);
    final double scale;
    if (local < 0.55) {
      final up = Curves.easeOutBack.transform((local / 0.55).clamp(0.0, 1.0));
      scale = 0.9 + (AppSizes.placePopScale - 0.9) * up.clamp(0.0, 1.08);
    } else {
      final down = Curves.easeOutCubic.transform(
        ((local - 0.55) / 0.45).clamp(0.0, 1.0),
      );
      scale = AppSizes.placePopScale + (1 - AppSizes.placePopScale) * down;
    }
    return [
      for (final cell in _placedCells)
        SnappingFitCell(cell: cell, piece: _placedPiece, scale: scale),
    ];
  }

  /// Normalized progress (`0.0` to `1.0`) of the completion shimmer wave
  /// during Phase 2, or `null` when not active.
  double? victoryWaveProgressAt(double t) {
    if (!hasVictoryWave || placeEnd >= 1 || t < placeEnd || t >= 1) {
      return null;
    }
    return ((t - placeEnd) / (1 - placeEnd)).clamp(0.0, 1.0);
  }
}
