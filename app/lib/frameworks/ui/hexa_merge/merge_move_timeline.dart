import 'package:flutter/animation.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../board/board_surface.dart';
import '../game/move_timeline.dart';

/// A tile sliding from [from] to [to] at eased [progress] (`0.0` to `1.0`).
final class SlidingTile<C extends Coord> {
  /// Creates a sliding tile snapshot.
  const SlidingTile({
    required this.from,
    required this.to,
    required this.tile,
    required this.progress,
  });

  /// Origin cell before the slide.
  final C from;

  /// Destination cell after the slide.
  final C to;

  /// The tile value being moved.
  final Tile tile;

  /// Eased interpolation factor from [from] to [to].
  final double progress;
}

/// A merged tile popping at [cell] with [scale] and a brief [flashOpacity].
final class PoppingTile<C extends Coord> {
  /// Creates a popping merged tile snapshot.
  const PoppingTile({
    required this.cell,
    required this.tile,
    required this.scale,
    required this.flashOpacity,
  });

  /// Cell where two tiles fused.
  final C cell;

  /// Resulting tile after fusion.
  final Tile tile;

  /// Scale factor (`1.0 -> AppSizes.mergePopScale -> 1.0`).
  final double scale;

  /// Opacity of the brief highlight flash (`0.0` to `1.0`).
  final double flashOpacity;
}

/// A newly spawned tile appearing at [cell] with [scale] and [opacity].
final class SpawningTile<C extends Coord> {
  /// Creates a spawning tile snapshot.
  const SpawningTile({
    required this.cell,
    required this.tile,
    required this.scale,
    required this.opacity,
  });

  /// Cell where the new tile appears.
  final C cell;

  /// The spawned tile.
  final Tile tile;

  /// Scale factor (`0.0 -> 1.0`).
  final double scale;

  /// Fade-in opacity (`0.0 -> 1.0`).
  final double opacity;
}

/// A tile taken away by a power at [cell], shrinking with [scale] and
/// fading with [opacity] (RN-HM-91, 93).
final class VanishingTile<C extends Coord> {
  /// Creates a vanishing tile snapshot.
  const VanishingTile({
    required this.cell,
    required this.tile,
    required this.scale,
    required this.opacity,
  });

  /// Cell the tile leaves.
  final C cell;

  /// The tile taken away.
  final Tile tile;

  /// Scale factor (`1.0 -> 0.0`).
  final double scale;

  /// Fade-out opacity (`1.0 -> 0.0`).
  final double opacity;
}

/// Pure temporal timeline for a Hexa Merge turn (SRP: no `Canvas`).
///
/// Runs up to three sequential phases from the domain events:
/// 1. Slide ([TilesSlid.moves], [AppMotion.transfer], [Curves.easeOutCubic]),
///    or the board effect of a power (RN-POD-42): the Swap slides its two
///    tiles into each other's cell ([TilesSwapped]) and the Hammer and the
///    Broom shrink the tiles they take away ([CellHammered], [TilesSwept],
///    [AppMotion.clear]).
/// 2. Merge pop ([TilesMerged], [AppMotion.mergePop], [Curves.easeOutBack]).
/// 3. Spawn ([TileSpawned], [AppMotion.spawn], scale + fade-in).
final class MergeMoveTimeline<C extends Coord>
    implements MoveTimeline<C, Tile, GameEvent<C>> {
  MergeMoveTimeline._({
    required this.previousBoard,
    required this.currentBoard,
    required this.duration,
    required this.slideEnd,
    required this.mergeEnd,
    required this.cues,
    required Map<C, C> moves,
    required List<TilesMerged<C>> merges,
    required List<TileSpawned<C>> spawns,
    required Map<C, Tile> vanished,
  }) : _moves = moves,
       _vanished = vanished,
       _merges = merges,
       _spawns = spawns,
       _movingOrigins = Set<C>.unmodifiable({...moves.keys, ...vanished.keys}),
       _mergedCells = Set<C>.unmodifiable([for (final m in merges) m.cell]),
       _spawnedCells = Set<C>.unmodifiable([for (final s in spawns) s.cell]);

  /// Builds a [MergeMoveTimeline] from [previousBoard], [state] and [events],
  /// or returns `null` when no tile moved, merged, spawned or vanished.
  static MergeMoveTimeline<C>? of<C extends Coord>(
    BoardSurface<C, Tile> previousBoard,
    MergeState<C> state,
    List<GameEvent<C>> events,
  ) {
    final slid = events.whereType<TilesSlid<C>>().firstOrNull;
    final swapped = events.whereType<TilesSwapped<C>>().firstOrNull;
    final merges = events.whereType<TilesMerged<C>>().toList();
    final spawns = events.whereType<TileSpawned<C>>().toList();
    final powers = [
      ...events.whereType<CellHammered<C>>(),
      ...events.whereType<TilesSwept<C>>(),
      ?swapped,
    ];
    final moves = <C, C>{
      ...?slid?.moves,
      if (swapped case TilesSwapped(:final first, :final second)) ...{
        first: second,
        second: first,
      },
    };
    // A stone the Hammer breaks has no tile: the modifiers layer stops
    // drawing it.
    final vanished = <C, Tile>{
      for (final event in events)
        for (final cell in switch (event) {
          CellHammered(:final cell) => [cell],
          TilesSwept(:final cells) => cells,
          _ => const <Never>[],
        })
          if (previousBoard.cell(cell) case final tile?) cell: tile,
    };
    if (moves.isEmpty && merges.isEmpty && spawns.isEmpty && vanished.isEmpty) {
      return null;
    }

    final slideDuration = moves.isNotEmpty
        ? AppMotion.transfer
        : vanished.isNotEmpty
        ? AppMotion.clear
        : Duration.zero;
    final mergeDuration = merges.isNotEmpty
        ? AppMotion.mergePop
        : Duration.zero;
    final spawnDuration = spawns.isNotEmpty ? AppMotion.spawn : Duration.zero;
    final total = slideDuration + mergeDuration + spawnDuration;
    if (total == Duration.zero) return null;

    final totalUs = total.inMicroseconds.toDouble();
    final slideEnd = slideDuration.inMicroseconds / totalUs;
    final mergeEnd = (slideDuration + mergeDuration).inMicroseconds / totalUs;

    final cues = <TimelineCue<GameEvent<C>>>[
      if (slid != null) TimelineCue(at: 0, event: slid),
      for (final power in powers) TimelineCue(at: 0, event: power),
      for (final merge in merges) TimelineCue(at: slideEnd, event: merge),
      for (final spawn in spawns) TimelineCue(at: mergeEnd, event: spawn),
    ];

    return MergeMoveTimeline._(
      previousBoard: previousBoard,
      currentBoard: BoardSurface.fromEntries(
        state.board.cells,
        state.board.cell,
      ),
      duration: total,
      slideEnd: slideEnd,
      mergeEnd: mergeEnd,
      cues: List<TimelineCue<GameEvent<C>>>.unmodifiable(cues),
      moves: moves,
      merges: merges,
      spawns: spawns,
      vanished: vanished,
    );
  }

  /// Board state before the move.
  final BoardSurface<C, Tile> previousBoard;

  /// Board state after the move.
  final BoardSurface<C, Tile> currentBoard;

  @override
  final Duration duration;

  /// Normalized end of Phase 1 (slide).
  final double slideEnd;

  /// Normalized end of Phase 2 (merge pop).
  final double mergeEnd;

  @override
  final List<TimelineCue<GameEvent<C>>> cues;

  final Map<C, C> _moves;
  final List<TilesMerged<C>> _merges;
  final List<TileSpawned<C>> _spawns;
  final Map<C, Tile> _vanished;
  final Set<C> _movingOrigins;
  final Set<C> _mergedCells;
  final Set<C> _spawnedCells;

  @override
  BoardSurface<C, Tile> boardAt(double t) =>
      t < slideEnd ? previousBoard : currentBoard;

  @override
  Set<C> hiddenCellsAt(double t) {
    if (t < slideEnd) return _movingOrigins;
    if (t < mergeEnd) return {..._mergedCells, ..._spawnedCells};
    if (t < 1) return _spawnedCells;
    return const {};
  }

  /// Sliding tiles active at progress [t] (empty outside Phase 1).
  List<SlidingTile<C>> slidingTilesAt(double t) {
    if (slideEnd <= 0 || t >= slideEnd) return const [];
    final local = (t / slideEnd).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(local);
    return [
      for (final MapEntry(key: from, value: to) in _moves.entries)
        if (previousBoard.cell(from) case final tile?)
          SlidingTile(from: from, to: to, tile: tile, progress: eased),
    ];
  }

  /// Tiles taken away by a power, shrinking at progress [t] (empty outside
  /// Phase 1).
  List<VanishingTile<C>> vanishingTilesAt(double t) {
    if (slideEnd <= 0 || t >= slideEnd) return const [];
    final local = Curves.easeIn.transform((t / slideEnd).clamp(0.0, 1.0));
    return [
      for (final MapEntry(key: cell, value: tile) in _vanished.entries)
        VanishingTile(
          cell: cell,
          tile: tile,
          scale: 1 - local,
          opacity: 1 - local,
        ),
    ];
  }

  /// Merging tiles popping at progress [t] (empty outside Phase 2).
  List<PoppingTile<C>> poppingTilesAt(double t) {
    if (mergeEnd <= slideEnd || t < slideEnd || t >= mergeEnd) return const [];
    final local = ((t - slideEnd) / (mergeEnd - slideEnd)).clamp(0.0, 1.0);
    final double scale;
    if (local < 0.5) {
      final up = Curves.easeOutBack.transform((local * 2).clamp(0.0, 1.0));
      scale = 1 + (AppSizes.mergePopScale - 1) * up.clamp(0.0, 1.1);
    } else {
      final down = Curves.easeOutCubic.transform(
        ((local - 0.5) * 2).clamp(0.0, 1.0),
      );
      scale = AppSizes.mergePopScale + (1 - AppSizes.mergePopScale) * down;
    }
    final flash = ((1 - local) * 0.45).clamp(0.0, 0.45);
    return [
      for (final merge in _merges)
        PoppingTile(
          cell: merge.cell,
          tile: merge.tile,
          scale: scale,
          flashOpacity: flash,
        ),
    ];
  }

  /// Newly spawned tiles appearing at progress [t] (empty outside Phase 3).
  List<SpawningTile<C>> spawningTilesAt(double t) {
    if (mergeEnd >= 1 || t < mergeEnd || t >= 1) return const [];
    final local = ((t - mergeEnd) / (1 - mergeEnd)).clamp(0.0, 1.0);
    final scale = Curves.easeOutBack.transform(local).clamp(0.0, 1.12);
    final opacity = Curves.easeOut.transform(local).clamp(0.0, 1.0);
    return [
      for (final spawn in _spawns)
        SpawningTile(
          cell: spawn.cell,
          tile: spawn.tile,
          scale: scale,
          opacity: opacity,
        ),
    ];
  }
}
