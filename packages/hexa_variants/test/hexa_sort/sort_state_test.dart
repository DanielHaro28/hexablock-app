import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// The state and the move are value objects, so they are built directly
/// with [SortStateMother] (D-176: no Testing API for value objects). The
/// tests of its validation call the constructor, because a Mother only
/// gives valid states.
void main() {
  const center = HexCoord(0, 0);
  final grr = ColorStackMother.of('GRR');

  /// A state built with the constructor, to check what it rejects.
  SortState<HexCoord> build({int goalsMet = 0, int score = 0, int moves = 0}) {
    final level = SortLevelMother.level();
    return SortState(
      level: level,
      board: level.board,
      tray: grr,
      random: Xorshift32(level.seed),
      goalsMet: goalsMet,
      score: score,
      moves: moves,
    );
  }

  group('RN-HS-50', () {
    test('should_throw_when_the_goals_met_are_negative', () {
      // Act
      SortState<HexCoord> invalid() => build(goalsMet: -1);

      // Assert
      expect(invalid, throwsArgumentError);
    });
  });

  group('RN-COM-50', () {
    test('should_throw_when_the_score_is_negative', () {
      // Act
      SortState<HexCoord> invalid() => build(score: -1);

      // Assert
      expect(invalid, throwsArgumentError);
    });
  });

  group('D-165', () {
    test('should_be_equal_when_the_level_and_the_board_are_the_same', () {
      // Arrange
      final state = SortStateMother.state(stacks: {center: grr});

      // Act
      final same = SortStateMother.state(stacks: {center: grr});

      // Assert
      expect(same, state);
      expect(same.hashCode, state.hashCode);
    });

    test('should_differ_when_the_level_has_another_version', () {
      // Arrange
      final state = SortStateMother.state();

      // Act
      final updated = SortStateMother.state(
        level: SortLevelMother.level(goals: 4),
      );

      // Assert
      expect(updated, isNot(state));
    });
  });

  group('RN-HS-52', () {
    test('should_differ_when_another_goal_was_met', () {
      // Arrange
      final state = SortStateMother.state();

      // Act
      final later = SortStateMother.state(goalsMet: 1);

      // Assert
      expect(later, isNot(state));
    });
  });

  group('RN-HS-61', () {
    test('should_throw_when_the_moves_are_negative', () {
      // Act
      SortState<HexCoord> invalid() => build(moves: -1);

      // Assert
      expect(invalid, throwsArgumentError);
    });

    test('should_differ_when_another_stack_was_placed', () {
      // Arrange
      final state = SortStateMother.state(moves: 1);

      // Act
      final later = SortStateMother.state(moves: 2);

      // Assert
      expect(later, isNot(state));
    });

    test('should_keep_the_moves_when_another_field_changes', () {
      // Arrange
      final state = SortStateMother.state(moves: 3);

      // Act
      final copy = state.copyWith(score: 4);

      // Assert
      expect(copy.moves, 3);
    });
  });

  group('RN-HS-20', () {
    test('should_differ_when_the_tray_offers_another_stack', () {
      // Arrange
      final state = SortStateMother.state();

      // Act
      final other = SortStateMother.state(tray: grr);

      // Assert
      expect(other, isNot(state));
    });
  });

  group('RN-HS-42', () {
    test('should_differ_when_the_last_stack_was_placed_on_another_cell', () {
      // Arrange
      final state = SortStateMother.state(lastPlaced: center);

      // Act
      final other = SortStateMother.state(lastPlaced: const HexCoord(1, 0));

      // Assert
      expect(other, isNot(state));
    });

    test('should_keep_the_last_placed_cell_when_another_field_changes', () {
      // Arrange
      final state = SortStateMother.state(lastPlaced: center);

      // Act
      final copy = state.copyWith(score: 4);

      // Assert
      expect(copy.lastPlaced, center);
    });
  });

  group('RN-HS-30', () {
    test('should_be_equal_when_two_moves_place_on_the_same_cell', () {
      // Arrange
      const move = PlaceStack(center);

      // Act
      const same = PlaceStack(HexCoord(0, 0));

      // Assert
      expect(same, move);
      expect(same.hashCode, move.hashCode);
      expect(same.toString(), contains('$center'));
    });

    test('should_differ_when_the_moves_place_on_other_cells', () {
      // Arrange
      const move = PlaceStack(center);

      // Act
      const other = PlaceStack(HexCoord(1, 0));

      // Assert
      expect(other, isNot(move));
    });
  });
}
