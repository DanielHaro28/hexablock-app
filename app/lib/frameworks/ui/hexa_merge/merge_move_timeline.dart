import 'package:flutter/animation.dart';

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_merge/merge_presentation_models.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../board/board_surface.dart';
import '../game/move_timeline.dart';

/// A tile sliding from [from] to [to] at eased [progress] (`0.0` to `1.0`).
final class SlidingTile {
  const SlidingTile({
    required this.from,
    required this.to,
    required this.tile,
    required this.progress,
  });

  final String from;
  final String to;
  final MergeTileVisual tile;
  final double progress;
}

/// A merged tile popping at [cell] with [scale] and a brief [flashOpacity].
final class PoppingTile {
  const PoppingTile({
    required this.cell,
    required this.tile,
    required this.scale,
    required this.flashOpacity,
  });

  final String cell;
  final MergeTileVisual tile;
  final double scale;
  final double flashOpacity;
}

/// A newly spawned tile appearing at [cell] with [scale] and [opacity].
final class SpawningTile {
  const SpawningTile({
    required this.cell,
    required this.tile,
    required this.scale,
    required this.opacity,
  });

  final String cell;
  final MergeTileVisual tile;
  final double scale;
  final double opacity;
}

/// A tile taken away by a power at [cell], shrinking with [scale] and
/// fading with [opacity] (RN-HM-91, 93).
final class VanishingTile {
  const VanishingTile({
    required this.cell,
    required this.tile,
    required this.scale,
    required this.opacity,
  });

  final String cell;
  final MergeTileVisual tile;
  final double scale;
  final double opacity;
}

/// Pure temporal timeline for a Hexa Merge turn (SRP: no `Canvas`, T-35).
final class MergeMoveTimeline
    implements
        MoveTimeline<
          String,
          MergeTileVisual,
          GameEventViewModel<MergeEventVisual>
        > {
  MergeMoveTimeline._({
    required this.previousBoard,
    required this.currentBoard,
    required this.duration,
    required this.slideEnd,
    required this.mergeEnd,
    required this.cues,
    required Map<String, String> moves,
    required List<MergeTilesMergedVisual> merges,
    required List<MergeTileSpawnedVisual> spawns,
    required Map<String, MergeTileVisual> vanished,
  }) : _moves = moves,
       _vanished = vanished,
       _merges = merges,
       _spawns = spawns,
       _movingOrigins = Set<String>.unmodifiable({
         ...moves.keys,
         ...vanished.keys,
       }),
       _mergedCells = Set<String>.unmodifiable([
         for (final m in merges) m.cellKey,
       ]),
       _spawnedCells = Set<String>.unmodifiable([
         for (final s in spawns) s.cellKey,
       ]);

  /// Builds a [MergeMoveTimeline] from [previousBoard], [currentBoard], and
  /// [events], or returns `null` when nothing animates.
  static MergeMoveTimeline? of(
    BoardSurface<String, MergeTileVisual> previousBoard,
    BoardSurface<String, MergeTileVisual> currentBoard,
    List<GameEventViewModel<MergeEventVisual>> events,
  ) {
    GameEventViewModel<MergeEventVisual>? slidEvent;
    MergeTilesSlidVisual? slid;
    GameEventViewModel<MergeEventVisual>? swappedEvent;
    MergeTilesSwappedVisual? swapped;
    final mergeEvents =
        <(GameEventViewModel<MergeEventVisual>, MergeTilesMergedVisual)>[];
    final spawnEvents =
        <(GameEventViewModel<MergeEventVisual>, MergeTileSpawnedVisual)>[];
    final powerEvents = <GameEventViewModel<MergeEventVisual>>[];
    final vanished = <String, MergeTileVisual>{};

    for (final event in events) {
      if (event case VariantEventViewModel(:final visual)) {
        switch (visual) {
          case MergeTilesSlidVisual():
            slidEvent ??= event;
            slid ??= visual;
          case MergeTilesSwappedVisual():
            swappedEvent ??= event;
            swapped ??= visual;
            powerEvents.add(event);
          case MergeTilesMergedVisual():
            mergeEvents.add((event, visual));
          case MergeTileSpawnedVisual():
            spawnEvents.add((event, visual));
          case MergeCellHammeredVisual(:final cellKey):
            powerEvents.add(event);
            if (previousBoard.cell(cellKey) case final tile?) {
              vanished[cellKey] = tile;
            }
          case MergeTilesSweptVisual(:final cells):
            powerEvents.add(event);
            for (final cell in cells) {
              if (previousBoard.cell(cell) case final tile?) {
                vanished[cell] = tile;
              }
            }
          case MergeStonePlacedVisual() ||
              MergeTileFellAsleepVisual() ||
              MergeTileWokeUpVisual() ||
              MergeFlowerPlacedVisual() ||
              MergeFlowerUsedVisual():
            break;
        }
      }
    }

    final moves = <String, String>{
      ...?slid?.moves,
      if (swapped case MergeTilesSwappedVisual(
        :final firstKey,
        :final secondKey,
      )) ...{
        firstKey: secondKey,
        secondKey: firstKey,
      },
    };
    if (moves.isEmpty &&
        mergeEvents.isEmpty &&
        spawnEvents.isEmpty &&
        vanished.isEmpty) {
      return null;
    }

    final slideDuration = moves.isNotEmpty
        ? AppMotion.transfer
        : vanished.isNotEmpty
        ? AppMotion.clear
        : Duration.zero;
    final mergeDuration = mergeEvents.isNotEmpty
        ? AppMotion.mergePop
        : Duration.zero;
    final spawnDuration = spawnEvents.isNotEmpty
        ? AppMotion.spawn
        : Duration.zero;
    final total = slideDuration + mergeDuration + spawnDuration;
    if (total == Duration.zero) return null;

    final totalUs = total.inMicroseconds.toDouble();
    final slideEnd = slideDuration.inMicroseconds / totalUs;
    final mergeEnd = (slideDuration + mergeDuration).inMicroseconds / totalUs;

    final cues = <TimelineCue<GameEventViewModel<MergeEventVisual>>>[
      if (slidEvent != null) TimelineCue(at: 0, event: slidEvent),
      for (final power in powerEvents) TimelineCue(at: 0, event: power),
      for (final (event, _) in mergeEvents)
        TimelineCue(at: slideEnd, event: event),
      for (final (event, _) in spawnEvents)
        TimelineCue(at: mergeEnd, event: event),
    ];

    return MergeMoveTimeline._(
      previousBoard: previousBoard,
      currentBoard: currentBoard,
      duration: total,
      slideEnd: slideEnd,
      mergeEnd: mergeEnd,
      cues:
          List<TimelineCue<GameEventViewModel<MergeEventVisual>>>.unmodifiable(
            cues,
          ),
      moves: moves,
      merges: [for (final (_, m) in mergeEvents) m],
      spawns: [for (final (_, s) in spawnEvents) s],
      vanished: vanished,
    );
  }

  final BoardSurface<String, MergeTileVisual> previousBoard;
  final BoardSurface<String, MergeTileVisual> currentBoard;

  @override
  final Duration duration;

  final double slideEnd;
  final double mergeEnd;

  @override
  final List<TimelineCue<GameEventViewModel<MergeEventVisual>>> cues;

  final Map<String, String> _moves;
  final List<MergeTilesMergedVisual> _merges;
  final List<MergeTileSpawnedVisual> _spawns;
  final Map<String, MergeTileVisual> _vanished;
  final Set<String> _movingOrigins;
  final Set<String> _mergedCells;
  final Set<String> _spawnedCells;

  @override
  BoardSurface<String, MergeTileVisual> boardAt(double t) =>
      t < slideEnd ? previousBoard : currentBoard;

  @override
  Set<String> hiddenCellsAt(double t) {
    if (t < slideEnd) return _movingOrigins;
    if (t < mergeEnd) return {..._mergedCells, ..._spawnedCells};
    if (t < 1) return _spawnedCells;
    return const {};
  }

  List<SlidingTile> slidingTilesAt(double t) {
    if (slideEnd <= 0 || t >= slideEnd) return const [];
    final local = (t / slideEnd).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(local);
    return [
      for (final MapEntry(key: from, value: to) in _moves.entries)
        if (previousBoard.cell(from) case final tile?)
          SlidingTile(from: from, to: to, tile: tile, progress: eased),
    ];
  }

  List<VanishingTile> vanishingTilesAt(double t) {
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

  List<PoppingTile> poppingTilesAt(double t) {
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
          cell: merge.cellKey,
          tile: merge.tile,
          scale: scale,
          flashOpacity: flash,
        ),
    ];
  }

  List<SpawningTile> spawningTilesAt(double t) {
    if (mergeEnd >= 1 || t < mergeEnd || t >= 1) return const [];
    final local = ((t - mergeEnd) / (1 - mergeEnd)).clamp(0.0, 1.0);
    final scale = Curves.easeOutBack.transform(local).clamp(0.0, 1.12);
    final opacity = Curves.easeOut.transform(local).clamp(0.0, 1.0);
    return [
      for (final spawn in _spawns)
        SpawningTile(
          cell: spawn.cellKey,
          tile: spawn.tile,
          scale: scale,
          opacity: opacity,
        ),
    ];
  }
}
