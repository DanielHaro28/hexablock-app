import 'package:flutter/animation.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../board/board_surface.dart';
import '../game/move_timeline.dart';

/// A cell snapping onto the Hexa Fit figure with a light bounce.
final class SnappingFitCell<C extends Coord> {
  /// Creates a snapping cell snapshot.
  const SnappingFitCell({
    required this.cell,
    required this.piece,
    required this.scale,
  });

  /// Cell covered by the placed piece.
  final C cell;

  /// Placed piece identifier.
  final PieceId piece;

  /// Snap bounce scale (`0.9 -> AppSizes.placePopScale -> 1.0`).
  final double scale;
}

/// Pure temporal timeline for a Hexa Fit turn (SRP: no `Canvas`).
///
/// Phase 1: Snap with light bounce on [FitPiecePlaced] ([AppMotion.place]).
/// Phase 2 (on completion): Shimmer wave sweeping across the completed figure
/// ([AppMotion.victoryWave]) before the victory sheet appears (D-194).
final class FitMoveTimeline<C extends Coord>
    implements MoveTimeline<C, PieceId, GameEvent<C>> {
  FitMoveTimeline._(
    this._placedPiece,
    this._placedCells, {
    required this.currentBoard,
    required this.duration,
    required this.placeEnd,
    required this.hasVictoryWave,
    required this.cues,
  });

  /// Builds a [FitMoveTimeline] from [previousBoard], [state] and [events],
  /// or returns `null` when no piece was placed or moved.
  static FitMoveTimeline<C>? of<C extends Coord>(
    BoardSurface<C, PieceId> previousBoard,
    FitState<C> state,
    List<GameEvent<C>> events,
  ) {
    final placed = events.whereType<FitPiecePlaced<C>>().firstOrNull;
    final moved = events.whereType<FitPieceMoved<C>>().firstOrNull;
    final GameEvent<C>? primaryEvent = placed ?? moved;
    final PieceId? piece = placed?.piece ?? moved?.piece;
    final Set<C>? cells = placed?.cells ?? moved?.to;
    if (primaryEvent == null || piece == null || cells == null) return null;

    final won = events
        .whereType<PhaseChanged<C>>()
        .where(
          (event) => switch (event.to) {
            VictoryPhase() => true,
            PlayingPhase() ||
            PausedPhase() ||
            RescuePhase() ||
            ResolvingPhase() ||
            GameOverPhase() => false,
          },
        )
        .firstOrNull;
    final hasWave = won != null;
    final placeDuration = AppMotion.place;
    final waveDuration = hasWave ? AppMotion.victoryWave : Duration.zero;
    final total = placeDuration + waveDuration;
    final placeEnd = placeDuration.inMicroseconds / total.inMicroseconds;

    final cues = <TimelineCue<GameEvent<C>>>[
      TimelineCue(at: 0, event: primaryEvent),
      if (won != null) TimelineCue(at: placeEnd, event: won),
    ];

    return FitMoveTimeline._(
      piece,
      cells,
      currentBoard: BoardSurface.fromEntries(
        state.board.cells,
        state.board.cell,
      ),
      duration: total,
      placeEnd: placeEnd,
      hasVictoryWave: hasWave,
      cues: List<TimelineCue<GameEvent<C>>>.unmodifiable(cues),
    );
  }

  /// Board state after the turn.
  final BoardSurface<C, PieceId> currentBoard;

  @override
  final Duration duration;

  /// Normalized end of Phase 1 (snap).
  final double placeEnd;

  /// Whether Phase 2 plays a completion shimmer wave across the figure.
  final bool hasVictoryWave;

  @override
  final List<TimelineCue<GameEvent<C>>> cues;

  final PieceId _placedPiece;
  final Set<C> _placedCells;

  @override
  BoardSurface<C, PieceId> boardAt(double t) => currentBoard;

  @override
  Set<C> hiddenCellsAt(double t) => t < placeEnd ? _placedCells : const {};

  /// Snapping cells during Phase 1 (empty outside Phase 1).
  List<SnappingFitCell<C>> snappingCellsAt(double t) {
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
