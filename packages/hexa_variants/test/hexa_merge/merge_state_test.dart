import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// The state, the move and the events are value objects, so they are built
/// directly or with [MergeStateMother] (D-176: no Testing API for value
/// objects). The test of the validation calls the constructor, because a
/// Mother only gives valid states.
void main() {
  group('highestTile', () {
    test('should_give_the_largest_value_when_the_board_has_tiles', () {
      // Arrange
      final state = MergeStateMother.row([2, null, 512, 4, 8]);

      // Act
      final highest = state.highestTile;

      // Assert
      expect(highest, 512);
    });

    test('should_give_0_when_the_board_is_empty', () {
      // Arrange
      final state = MergeStateMother.state();

      // Act
      final highest = state.highestTile;

      // Assert
      expect(highest, 0);
    });
  });

  group('RN-COM-50', () {
    test('should_throw_when_the_score_is_negative', () {
      // Act
      MergeState<HexCoord> invalid() => MergeState(
        board: Board.of(MergeStateMother.topology, MergeStateMother.board),
        random: Xorshift32(MergeStateMother.seed),
        seed: MergeStateMother.seed,
        score: -1,
      );

      // Assert
      expect(invalid, throwsArgumentError);
    });
  });

  group('RN-COM-42', () {
    test('should_be_equal_when_the_tiles_the_score_and_the_generator_are', () {
      // Arrange
      final state = MergeStateMother.exampleHm1();

      // Act
      final same = MergeStateMother.exampleHm1();

      // Assert
      expect(same, state);
      expect(same.hashCode, state.hashCode);
    });

    test('should_differ_when_only_the_generator_differs', () {
      // Arrange
      final state = MergeStateMother.state();

      // Act
      final other = MergeStateMother.state(random: Xorshift32(99));

      // Assert
      expect(other, isNot(state));
    });

    test('should_keep_the_seed_when_the_generator_changes', () {
      // Arrange
      final state = MergeStateMother.state();

      // Act
      final next = state.copyWith(random: Xorshift32(99), score: 4);

      // Assert
      expect(next.seed, state.seed);
      expect(next.score, 4);
      expect(next.board, state.board);
    });
  });

  group('RN-HM-30', () {
    test('should_be_the_same_move_when_both_slides_go_the_same_way', () {
      // Act
      const slide = Slide(HexTopology.east);

      // Assert
      expect(slide, const Slide(HexTopology.east));
      expect(slide.hashCode, const Slide(HexTopology.east).hashCode);
      expect(slide, isNot(const Slide(HexTopology.west)));
      expect('$slide', contains('E'));
    });
  });

  group('RN-HM §11', () {
    test(
      'should_be_the_same_slide_event_when_the_moves_are_the_same_in_any_order',
      () {
        // Arrange
        final slid = TilesSlid(HexTopology.east, {
          const HexCoord(0, 0): const HexCoord(1, 0),
          const HexCoord(-1, 0): const HexCoord(0, 0),
        });

        // Act
        final same = TilesSlid(HexTopology.east, {
          const HexCoord(-1, 0): const HexCoord(0, 0),
          const HexCoord(0, 0): const HexCoord(1, 0),
        });

        // Assert
        expect(same, slid);
        expect(same.hashCode, slid.hashCode);
        expect('$same', contains('E'));
      },
    );

    test('should_differ_when_one_tile_moved_elsewhere', () {
      // Arrange
      final slid = TilesSlid(HexTopology.east, {
        const HexCoord(0, 0): const HexCoord(1, 0),
      });

      // Act
      final other = TilesSlid(HexTopology.east, {
        const HexCoord(0, 0): const HexCoord(2, 0),
      });

      // Assert
      expect(other, isNot(slid));
    });

    test('should_be_the_same_merge_when_the_cell_and_the_tile_are', () {
      // Arrange
      final merged = TilesMerged(const HexCoord(2, 0), Tile(8));

      // Act
      final same = TilesMerged(const HexCoord(2, 0), Tile(8));

      // Assert
      expect(same, merged);
      expect(same.hashCode, merged.hashCode);
      expect('$same', contains('8'));
      expect(same, isNot(TilesMerged(const HexCoord(2, 0), Tile(4))));
    });

    test('should_name_the_score_and_the_seed_when_the_state_is_printed', () {
      // Act
      final text = '${MergeStateMother.state(score: 12)}';

      // Assert
      expect(text, allOf(contains('12'), contains('${MergeStateMother.seed}')));
    });
  });

  group('RN-HM-01', () {
    test('should_print_its_value_and_hash_like_another_tile_of_that_value', () {
      // Act
      final tile = Tile(64);

      // Assert
      expect('$tile', contains('64'));
      expect(tile.hashCode, Tile(64).hashCode);
    });
  });

  group('RN-HM-101', () {
    test('should_throw_when_a_stone_is_on_a_tile', () {
      // Arrange
      final valid = MergeStateMother.state(tiles: {const HexCoord(0, 0): 2});

      // Act
      MergeState<HexCoord> invalid() => MergeState(
        board: valid.board,
        random: valid.random,
        seed: valid.seed,
        stones: {const HexCoord(0, 0)},
      );

      // Assert
      expect(invalid, throwsArgumentError);
    });

    test('should_throw_when_a_stone_is_off_the_board', () {
      // Arrange
      final valid = MergeStateMother.state();

      // Act
      MergeState<HexCoord> invalid() => MergeState(
        board: valid.board,
        random: valid.random,
        seed: valid.seed,
        stones: {const HexCoord(5, 0)},
      );

      // Assert
      expect(invalid, throwsArgumentError);
    });

    test('should_be_the_same_stone_event_when_the_cell_is', () {
      // Arrange
      const placed = StonePlaced(HexCoord(1, 0));

      // Act
      const same = StonePlaced(HexCoord(1, 0));

      // Assert
      expect(same, placed);
      expect(same.hashCode, placed.hashCode);
      expect('$same', contains('StonePlaced'));
      expect(same, isNot(const StonePlaced(HexCoord(0, 1))));
    });
  });

  group('RN-HM-102', () {
    test('should_throw_when_an_empty_cell_is_asleep', () {
      // Arrange
      final valid = MergeStateMother.state();

      // Act
      MergeState<HexCoord> invalid() => MergeState(
        board: valid.board,
        random: valid.random,
        seed: valid.seed,
        asleep: {const HexCoord(0, 0): 3},
      );

      // Assert
      expect(invalid, throwsArgumentError);
    });

    test('should_throw_when_a_tile_sleeps_for_no_slide', () {
      // Arrange
      final valid = MergeStateMother.state(tiles: {const HexCoord(0, 0): 2});

      // Act
      MergeState<HexCoord> invalid() => MergeState(
        board: valid.board,
        random: valid.random,
        seed: valid.seed,
        asleep: {const HexCoord(0, 0): 0},
      );

      // Assert
      expect(invalid, throwsArgumentError);
    });

    test('should_be_the_same_sleep_event_when_the_cell_and_the_slides_are', () {
      // Arrange
      const fellAsleep = TileFellAsleep(HexCoord(1, 0), 3);

      // Act
      const same = TileFellAsleep(HexCoord(1, 0), 3);

      // Assert
      expect(same, fellAsleep);
      expect(same.hashCode, fellAsleep.hashCode);
      expect('$same', allOf(contains('TileFellAsleep'), contains('3')));
      expect(same, isNot(const TileFellAsleep(HexCoord(1, 0), 2)));
    });

    test('should_be_the_same_wake_up_event_when_the_cell_is', () {
      // Arrange
      const wokeUp = TileWokeUp(HexCoord(1, 0));

      // Act
      const same = TileWokeUp(HexCoord(1, 0));

      // Assert
      expect(same, wokeUp);
      expect(same.hashCode, wokeUp.hashCode);
      expect('$same', contains('TileWokeUp'));
      expect(same, isNot(const TileWokeUp(HexCoord(0, 1))));
    });
  });

  group('RN-HM-103', () {
    test('should_throw_when_the_flower_is_on_a_stone', () {
      // Arrange
      final valid = MergeStateMother.state();

      // Act
      MergeState<HexCoord> invalid() => MergeState(
        board: valid.board,
        random: valid.random,
        seed: valid.seed,
        stones: {const HexCoord(0, 0)},
        flower: const HexCoord(0, 0),
      );

      // Assert
      expect(invalid, throwsArgumentError);
    });

    test('should_be_the_same_flower_events_when_the_cell_is', () {
      // Arrange
      const placed = FlowerPlaced(HexCoord(1, 0));
      const used = FlowerUsed(HexCoord(1, 0));

      // Act
      const samePlaced = FlowerPlaced(HexCoord(1, 0));
      const sameUsed = FlowerUsed(HexCoord(1, 0));

      // Assert
      expect(samePlaced, placed);
      expect(samePlaced.hashCode, placed.hashCode);
      expect('$samePlaced', contains('FlowerPlaced'));
      expect(sameUsed, used);
      expect(sameUsed.hashCode, used.hashCode);
      expect('$sameUsed', contains('FlowerUsed'));
      expect(sameUsed, isNot(placed));
    });
  });
}
