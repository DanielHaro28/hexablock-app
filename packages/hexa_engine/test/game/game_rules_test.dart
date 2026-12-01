import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The skeleton of a turn (`GameRules.playTurn`, D-36), played by the rules
/// alone on a row of two cells.
void main() {
  /// A coordinate for the value-object test, which builds reasons directly.
  const first = FakeCoord(0, 0);

  group('RN-COM-20', () {
    test('should_run_apply_resolve_and_after_resolve_in_order_when_valid', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2);

      // Act
      rules.whenTheRulesPlay(0);

      // Assert
      rules
        ..thenTheStepsRunAre(['apply', 'resolve', 'afterResolve'])
        ..thenTheCellIsTaken(0);
    });

    test('should_run_every_step_when_the_rules_have_no_resolution', () {
      // Arrange
      final rules = GameEngineTestApi()
          .givenAGameOf(2)
          .givenRulesWithOnlyTheRequiredSteps();

      // Act
      rules.whenTheRulesPlay(0);

      // Assert
      rules
        ..thenTheStepsRunAre(['apply'])
        ..thenTheEventsOfThePlayAre(const [FakeEvent('apply')])
        ..thenTheOutcomeIs(const Ongoing());
    });
  });

  group('RN-COM-21', () {
    test('should_return_the_same_state_when_the_move_is_invalid', () {
      // Arrange
      final rules = GameEngineTestApi()
          .givenAGameOf(2)
          .givenEveryTurnScores(10)
          .givenTheCellIsTaken(0);

      // Act
      rules.whenTheRulesPlay(0);

      // Assert
      rules
        ..thenTheTurnIsRejectedAndTheStateIsTheSame()
        ..thenTheStepsRunAre([])
        ..thenTheScoreIs(0);
    });

    test('should_not_run_any_step_when_the_move_is_invalid', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2).givenTheCellIsTaken(0);

      // Act
      rules.whenTheRulesPlay(0);

      // Assert
      rules.thenTheRulesAppliedNothing();
    });

    test('should_say_a_move_is_not_valid_when_its_cell_is_taken', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2).givenTheCellIsTaken(0);

      // Act
      rules.whenTheRulesCheck(0);

      // Assert
      rules.thenTheMoveIsNotValid();
    });

    test('should_say_a_move_is_valid_when_its_cell_is_empty', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2).givenTheCellIsTaken(0);

      // Act
      rules.whenTheRulesCheck(1);

      // Assert
      rules.thenTheMoveIsValid();
    });
  });

  group('D-95', () {
    test('should_carry_the_reason_of_the_rules_when_the_cell_is_taken', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2).givenTheCellIsTaken(0);

      // Act
      rules.whenTheRulesPlay(0);

      // Assert
      rules.thenTheMoveIsRejectedBecauseTheCellIsTaken(0);
    });

    test('should_carry_the_generic_reason_when_the_move_is_off_the_board', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2);

      // Act
      rules.whenTheRulesPlayOffTheBoard();

      // Assert
      rules.thenTheMoveIsRejectedBecause(const InvalidMove());
    });

    test('should_compare_reasons_without_fields_by_type_when_comparing', () {
      // Arrange: a reason is a value object (D-176, the exception)
      final built = [const InvalidMove()].single;

      // Act
      final same = built == const InvalidMove();

      // Assert
      expect(same, isTrue);
      expect(built.hashCode, const InvalidMove().hashCode);
      expect(const InvalidMove(), isNot(const CellOccupied(first)));
    });
  });

  group('RN-COM-22', () {
    test('should_resolve_once_and_keep_its_stable_result_when_valid', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2).givenEveryTurnScores(5);

      // Act
      rules.whenTheRulesPlay(0);

      // Assert: repeating until stable is each variant's resolve (RN-COM-22);
      // the skeleton calls it once and keeps what it returns.
      rules
        ..thenTheStepsRunAre(['apply', 'resolve', 'afterResolve'])
        ..thenTheScoreIs(5);
    });
  });

  group('RN-COM-23', () {
    test('should_evaluate_the_state_after_every_step_when_valid', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2);

      // Act
      rules.whenTheRulesPlay(0);

      // Assert
      rules.thenTheRulesEvaluatedOnlyTheStateAfterEveryStep();
    });

    test('should_be_ongoing_when_some_move_is_still_valid', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2);

      // Act
      rules.whenTheRulesPlay(0);

      // Assert
      rules.thenTheOutcomeIs(const Ongoing());
    });

    test('should_be_a_defeat_by_default_when_no_move_is_valid', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2).givenTheCellIsTaken(0);

      // Act
      rules.whenTheRulesPlay(1);

      // Assert
      rules.thenTheOutcomeIs(const Defeat());
    });

    test('should_be_a_victory_when_victory_and_defeat_hold_together', () {
      // Arrange
      final rules = GameEngineTestApi()
          .givenAGameOf(2)
          .givenTheCellIsTaken(0)
          .givenTheGameIsWonWhenTheBoardIsFull();

      // Act
      rules.whenTheRulesPlay(1);

      // Assert
      rules.thenTheOutcomeIs(const Victory());
    });
  });

  group('RN-COM-25', () {
    test('should_list_the_events_of_every_step_in_order_when_valid', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2);

      // Act
      rules.whenTheRulesPlay(0);

      // Assert
      rules.thenTheEventsOfThePlayAre(const [
        FakeEvent('apply'),
        FakeEvent('resolve'),
        FakeEvent('afterResolve'),
      ]);
    });

    test('should_not_allow_changing_the_events_when_reading_them', () {
      // Arrange
      final rules = GameEngineTestApi().givenAGameOf(2);

      // Act
      rules.whenTheRulesPlay(0);

      // Assert
      rules.thenTheEventsOfThePlayCannotBeChanged();
    });
  });
}
