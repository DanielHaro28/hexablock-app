import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/game_cubit_bridge.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_move_timeline.dart';

void main() {
  group('T-27 · SortMoveTimeline', () {
    test('should_return_null_when_no_sort_events_occurred', () {
      // Arrange
      final state = SortStateMother.state();

      // Act
      final timeline = SortMoveTimeline.of(
        boardSurfaceOfBoard(state.board),
        state,
        const <GameEvent<HexCoord>>[],
      );

      // Assert
      expect(timeline, isNull);
    });

    test('should_hide_placed_cell_and_emit_place_cue_when_stack_is_placed', () {
      // Arrange
      final placedStack = ColorStackMother.of('BR');
      const target = HexCoord(0, 0);
      final before = SortStateMother.state();
      final after = SortStateMother.state(
        stacks: {target: placedStack},
        moves: 1,
        lastPlaced: target,
      );
      final placed = StackPlaced<HexCoord>(target, placedStack);

      // Act
      final timeline = SortMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [placed],
      );

      // Assert
      expect(timeline, isNotNull);
      expect(timeline!.duration, AppMotion.place);
      expect(timeline.cues.map((c) => c.event), [placed]);
      expect(timeline.cues.first.at, 0);
      expect(timeline.hiddenCellsAt(0.5), {target});
      expect(timeline.placingStackAt(0.25)?.cell, target);
      expect(timeline.placingStackAt(0.25)?.stack, placedStack);
      expect(timeline.hiddenCellsAt(1.0), isEmpty);
    });

    test(
      'should_stagger_flying_tiles_with_real_layer_heights_and_180_flip_when_'
      'transfer_plays',
      () {
        // Arrange
        const origin = HexCoord(0, 0);
        const destination = HexCoord(1, 0);
        final before = SortStateMother.state(
          stacks: {destination: ColorStackMother.of('GY')},
        );
        final after = SortStateMother.state(
          stacks: {
            origin: ColorStackMother.of('R'),
            destination: ColorStackMother.of('GYYY'),
          },
          moves: 1,
          lastPlaced: origin,
        );
        final placed = StackPlaced<HexCoord>(
          origin,
          ColorStackMother.of('RYY'),
        );
        final transfer = const StackTransferred<HexCoord>(
          origin,
          destination,
          ColorStackMother.yellow,
          2,
        );

        // Act
        final timeline = SortMoveTimeline.of(
          boardSurfaceOfBoard(before.board),
          after,
          [placed, transfer],
        )!;
        final totalUs = timeline.duration.inMicroseconds;
        final placeEnd = AppMotion.place.inMicroseconds / totalUs;
        final midFirstFlight =
            (AppMotion.place + AppMotion.tileInterval).inMicroseconds / totalUs;

        // Assert
        expect(timeline.cues.map((c) => c.event), [placed, transfer]);
        expect(timeline.cues[1].at, closeTo(placeEnd, 1e-6));

        final flying = timeline.flyingTilesAt(midFirstFlight);
        expect(flying, hasLength(2));
        expect(flying[0].from, origin);
        expect(flying[0].to, destination);
        expect(flying[0].color, ColorStackMother.yellow);
        expect(flying[0].fromLayer, 2);
        expect(flying[0].toLayer, 2);
        expect(flying[0].flipAngle, inExclusiveRange(0.0, 3.1416));
        expect(flying[1].fromLayer, 1);
        expect(flying[1].toLayer, 3);
        expect(flying[0].progress, greaterThan(flying[1].progress));
      },
    );

    test('should_update_origin_on_launch_and_destination_on_landing_when_tiles_'
        'fly', () {
      // Arrange
      const origin = HexCoord(0, 0);
      const destination = HexCoord(1, 0);
      final before = SortStateMother.state(
        stacks: {destination: ColorStackMother.of('GY')},
      );
      final after = SortStateMother.state(
        stacks: {
          origin: ColorStackMother.of('R'),
          destination: ColorStackMother.of('GYYY'),
        },
        moves: 1,
        lastPlaced: origin,
      );
      final placed = StackPlaced<HexCoord>(origin, ColorStackMother.of('RYY'));
      final transfer = const StackTransferred<HexCoord>(
        origin,
        destination,
        ColorStackMother.yellow,
        2,
      );
      final timeline = SortMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [placed, transfer],
      )!;
      final totalUs = timeline.duration.inMicroseconds;
      final whileBothInAir =
          (AppMotion.place +
                  AppMotion.tileInterval +
                  const Duration(milliseconds: 20))
              .inMicroseconds /
          totalUs;
      final afterFirstLanded =
          (AppMotion.place +
                  AppMotion.transfer +
                  const Duration(milliseconds: 10))
              .inMicroseconds /
          totalUs;

      // Act
      final boardMid = timeline.boardAt(whileBothInAir);
      final boardAfterFirst = timeline.boardAt(afterFirstLanded);

      // Assert: both launched from origin, none landed yet at whileBothInAir
      expect(boardMid.cell(origin), ColorStackMother.of('R'));
      expect(boardMid.cell(destination), ColorStackMother.of('GY'));

      // After first lands, destination grows by 1 while second is still flying
      expect(boardAfterFirst.cell(origin), ColorStackMother.of('R'));
      expect(boardAfterFirst.cell(destination), ColorStackMother.of('GYY'));
    });

    test('should_sequence_place_transfer_goal_and_followup_transfer_with_cues_'
        'when_cascade_runs', () {
      // Arrange
      const origin = HexCoord(1, -1);
      const neighbor = HexCoord(2, -2);
      final before = SortStateMother.state(
        stacks: {neighbor: ColorStackMother.of('GYYYYYYY')},
      );
      final after = SortStateMother.state(
        stacks: {origin: ColorStackMother.of('GGGG')},
        goalsMet: 1,
        score: 104,
        moves: 1,
        lastPlaced: origin,
      );
      final placed = StackPlaced<HexCoord>(
        origin,
        ColorStackMother.of('GGGYYY'),
      );
      final firstTransfer = const StackTransferred<HexCoord>(
        origin,
        neighbor,
        ColorStackMother.yellow,
        3,
      );
      final goal = const GoalCompleted<HexCoord>(
        neighbor,
        ColorStackMother.yellow,
        10,
      );
      final secondTransfer = const StackTransferred<HexCoord>(
        neighbor,
        origin,
        ColorStackMother.green,
        1,
      );

      // Act
      final timeline = SortMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [placed, firstTransfer, goal, secondTransfer],
      )!;

      // Assert
      expect(timeline.cues.map((c) => c.event), [
        placed,
        firstTransfer,
        goal,
        secondTransfer,
      ]);
      for (var i = 1; i < timeline.cues.length; i++) {
        expect(timeline.cues[i].at, greaterThan(timeline.cues[i - 1].at));
      }
    });

    test('should_lift_flash_and_shrink_goal_block_while_keeping_remaining_'
        'tiles_when_goal_completes', () {
      // Arrange
      const origin = HexCoord(1, -1);
      const neighbor = HexCoord(2, -2);
      final before = SortStateMother.state(
        stacks: {neighbor: ColorStackMother.of('GYYYYYYY')},
      );
      final after = SortStateMother.state(
        stacks: {
          origin: ColorStackMother.of('GGG'),
          neighbor: ColorStackMother.of('G'),
        },
        goalsMet: 1,
        moves: 1,
        lastPlaced: origin,
      );
      final placed = StackPlaced<HexCoord>(
        origin,
        ColorStackMother.of('GGGYYY'),
      );
      final transfer = const StackTransferred<HexCoord>(
        origin,
        neighbor,
        ColorStackMother.yellow,
        3,
      );
      final goal = const GoalCompleted<HexCoord>(
        neighbor,
        ColorStackMother.yellow,
        10,
      );
      final timeline = SortMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        [placed, transfer, goal],
      )!;
      final goalStart = timeline.cues[2].at;
      final midGoal = (goalStart + 1.0) / 2;

      // Act
      final clearing = timeline.clearingGoalAt(midGoal);
      final boardDuringGoal = timeline.boardAt(midGoal);

      // Assert
      expect(clearing, isNotNull);
      expect(clearing!.cell, neighbor);
      expect(clearing.color, ColorStackMother.yellow);
      expect(clearing.count, 10);
      expect(clearing.baseLayer, 1);
      expect(clearing.liftProgress, greaterThan(0));
      expect(clearing.scale, inExclusiveRange(0.0, 1.0));
      expect(clearing.opacity, inExclusiveRange(0.0, 1.0));
      expect(boardDuringGoal.cell(neighbor), ColorStackMother.of('G'));
    });

    test('should_return_null_when_events_do_not_match_final_board', () {
      // Arrange
      final state = SortStateMother.state();
      const origin = HexCoord(0, 0);
      const destination = HexCoord(1, 0);
      const bogusTransfer = StackTransferred<HexCoord>(
        origin,
        destination,
        ColorStackMother.red,
        3,
      );

      // Act
      final timeline = SortMoveTimeline.of(
        boardSurfaceOfBoard(state.board),
        state,
        [bogusTransfer],
      );

      // Assert
      expect(timeline, isNull);
    });

    test('should_return_null_when_a_stack_is_removed_by_hammer', () {
      // Arrange
      const cell = HexCoord(0, 0);
      final before = SortStateMother.state(
        stacks: {cell: ColorStackMother.of('BR')},
      );
      final after = SortStateMother.state(powersUsed: 1);

      // Act
      final timeline = SortMoveTimeline.of(
        boardSurfaceOfBoard(before.board),
        after,
        const [StackRemoved<HexCoord>(cell)],
      );

      // Assert
      expect(timeline, isNull);
    });

    test(
      'should_animate_cascade_from_swapped_board_when_stacks_are_swapped',
      () {
        // Arrange
        const first = HexCoord(0, 0);
        const second = HexCoord(1, 0);
        const neighbor = HexCoord(0, 1);
        final before = SortStateMother.state(
          stacks: {
            first: ColorStackMother.of('G'),
            second: ColorStackMother.of('RRR'),
            neighbor: ColorStackMother.of('R'),
          },
        );
        final after = SortStateMother.state(
          stacks: {
            first: ColorStackMother.of('RRRR'),
            second: ColorStackMother.of('G'),
          },
          score: 1,
          powersUsed: 1,
        );
        const swap = StacksSwapped<HexCoord>(first, second);
        const transfer = StackTransferred<HexCoord>(
          neighbor,
          first,
          ColorStackMother.red,
          1,
        );

        // Act
        final timeline = SortMoveTimeline.of(
          boardSurfaceOfBoard(before.board),
          after,
          const [swap, transfer],
        );

        // Assert
        expect(timeline, isNotNull);
        expect(timeline!.cues.map((c) => c.event), [transfer]);
        expect(timeline.boardAt(0.0).cell(first), ColorStackMother.of('RRR'));
        expect(timeline.boardAt(0.0).cell(second), ColorStackMother.of('G'));
        expect(timeline.boardAt(1.0).cell(first), ColorStackMother.of('RRRR'));
      },
    );
  });
}
