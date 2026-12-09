import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/theme/app_sizes.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_move_timeline.dart';

void main() {
  group('T-26 · MergeMoveTimeline', () {
    test('should_return_null_when_no_merge_events_occurred', () {
      // Arrange
      final previous = MergeStateMother.exampleHm4();

      // Act
      final timeline = MergeMoveTimeline.of(
        previous.board,
        previous,
        const <GameEvent<HexCoord>>[],
      );

      // Assert
      expect(timeline, isNull);
    });

    test(
      'should_compute_slide_merge_and_spawn_phases_with_cues_when_all_events_present',
      () {
        // Arrange
        final before = MergeStateMother.row([2, null, 2, null, null]);
        final after = MergeStateMother.state(
          tiles: {const HexCoord(2, 0): 4, const HexCoord(-2, 0): 2},
          score: 4,
        );
        final slid = TilesSlid<HexCoord>(HexTopology.east, {
          const HexCoord(-2, 0): const HexCoord(2, 0),
          const HexCoord(0, 0): const HexCoord(2, 0),
        });
        final merged = TilesMerged<HexCoord>(const HexCoord(2, 0), Tile(4));
        final spawned = TileSpawned<HexCoord>(const HexCoord(-2, 0), Tile(2));

        // Act
        final timeline = MergeMoveTimeline.of(before.board, after, [
          slid,
          merged,
          spawned,
        ]);

        // Assert
        expect(timeline, isNotNull);
        expect(
          timeline!.duration,
          AppMotion.transfer + AppMotion.mergePop + AppMotion.spawn,
        );
        expect(timeline.cues.map((c) => c.event), [slid, merged, spawned]);
        expect(timeline.cues[0].at, 0);
        expect(timeline.cues[1].at, greaterThan(0));
        expect(timeline.cues[2].at, greaterThan(timeline.cues[1].at));
      },
    );

    test(
      'should_interpolate_sliding_tiles_and_hide_origins_during_phase_one',
      () {
        // Arrange
        final before = MergeStateMother.row([2, null, null, null, null]);
        final after = MergeStateMother.state(
          tiles: {const HexCoord(2, 0): 2, const HexCoord(-2, 0): 2},
        );
        final slid = TilesSlid<HexCoord>(HexTopology.east, {
          const HexCoord(-2, 0): const HexCoord(2, 0),
        });
        final spawned = TileSpawned<HexCoord>(const HexCoord(-2, 0), Tile(2));
        final timeline = MergeMoveTimeline.of(before.board, after, [
          slid,
          spawned,
        ])!;

        // Act
        final slidingAtMid = timeline.slidingTilesAt(0.25);
        final hiddenAtMid = timeline.hiddenCellsAt(0.25);

        // Assert
        expect(timeline.boardAt(0.25), before.board);
        expect(hiddenAtMid, {const HexCoord(-2, 0)});
        expect(slidingAtMid, hasLength(1));
        expect(slidingAtMid.first.from, const HexCoord(-2, 0));
        expect(slidingAtMid.first.to, const HexCoord(2, 0));
        expect(slidingAtMid.first.tile, Tile(2));
        expect(slidingAtMid.first.progress, inExclusiveRange(0.0, 1.0));
      },
    );

    test(
      'should_pop_merged_tiles_and_hide_spawns_during_phase_two',
      () {
        // Arrange
        final before = MergeStateMother.row([2, null, 2, null, null]);
        final after = MergeStateMother.state(
          tiles: {const HexCoord(2, 0): 4, const HexCoord(-2, 0): 2},
          score: 4,
        );
        final slid = TilesSlid<HexCoord>(HexTopology.east, {
          const HexCoord(-2, 0): const HexCoord(2, 0),
          const HexCoord(0, 0): const HexCoord(2, 0),
        });
        final merged = TilesMerged<HexCoord>(const HexCoord(2, 0), Tile(4));
        final spawned = TileSpawned<HexCoord>(const HexCoord(-2, 0), Tile(2));
        final timeline = MergeMoveTimeline.of(before.board, after, [
          slid,
          merged,
          spawned,
        ])!;
        final midMerge = (timeline.slideEnd + timeline.mergeEnd) / 2;

        // Act
        final popping = timeline.poppingTilesAt(midMerge);
        final hidden = timeline.hiddenCellsAt(midMerge);

        // Assert
        expect(timeline.boardAt(midMerge), after.board);
        expect(hidden, {const HexCoord(2, 0), const HexCoord(-2, 0)});
        expect(popping, hasLength(1));
        expect(popping.first.cell, const HexCoord(2, 0));
        expect(popping.first.tile, Tile(4));
        expect(popping.first.scale, closeTo(AppSizes.mergePopScale, 0.05));
        expect(popping.first.flashOpacity, greaterThan(0));
      },
    );

    test(
      'should_scale_and_fade_in_spawned_tiles_during_phase_three',
      () {
        // Arrange
        final before = MergeStateMother.row([2, null, null, null, null]);
        final after = MergeStateMother.state(
          tiles: {const HexCoord(2, 0): 2, const HexCoord(-2, 0): 2},
        );
        final slid = TilesSlid<HexCoord>(HexTopology.east, {
          const HexCoord(-2, 0): const HexCoord(2, 0),
        });
        final spawned = TileSpawned<HexCoord>(const HexCoord(-2, 0), Tile(2));
        final timeline = MergeMoveTimeline.of(before.board, after, [
          slid,
          spawned,
        ])!;
        final midSpawn = (timeline.mergeEnd + 1) / 2;

        // Act
        final spawning = timeline.spawningTilesAt(midSpawn);
        final hidden = timeline.hiddenCellsAt(midSpawn);

        // Assert
        expect(timeline.boardAt(midSpawn), after.board);
        expect(hidden, {const HexCoord(-2, 0)});
        expect(spawning, hasLength(1));
        expect(spawning.first.cell, const HexCoord(-2, 0));
        expect(spawning.first.tile, Tile(2));
        expect(spawning.first.scale, greaterThan(0));
        expect(spawning.first.opacity, inExclusiveRange(0.0, 1.0));
      },
    );
  });
}
