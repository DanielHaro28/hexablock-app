import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/persistence_test_api.dart';

/// `DriftUnitOfWork` runs a unit of work as one Drift transaction (D-158),
/// and `runEither` undoes a unit that answers a `Left` (D-171). Each unit
/// saves a record of the guest, so what the device keeps afterwards shows
/// whether its writes were kept or undone.
void main() {
  const linesHex = GameKey('hexa-lines', 'hex');
  const linesSquare = GameKey('hexa-lines', 'square');

  group('D-158', () {
    test('should_keep_nothing_when_the_unit_fails_after_a_write', () async {
      // Arrange
      final persistence = PersistenceTestApi();

      // Act
      await persistence.whenAUnitSavesThenThrows(
        linesHex,
        ProgressMother.record(score: 300),
      );

      // Assert
      persistence.thenItFailsWithAPersistenceException();
      await persistence.thenNothingIsStoredFor(ProfileId.guest, linesHex);
    });

    test('should_return_what_the_unit_returns_when_it_succeeds', () async {
      // Arrange
      final persistence = PersistenceTestApi();

      // Act
      await persistence.whenAUnitSavesThenReturns(
        linesHex,
        ProgressMother.record(score: 300),
        'done',
      );

      // Assert
      persistence.thenTheUnitReturned('done');
    });

    test('should_keep_the_writes_when_the_unit_succeeds', () async {
      // Arrange
      final persistence = PersistenceTestApi();

      // Act
      await persistence.whenAUnitSavesThenReturns(
        linesHex,
        ProgressMother.record(score: 300),
        'done',
      );

      // Assert
      await persistence.thenTheStoredProgressIs(
        ProfileId.guest,
        linesHex,
        ProgressMother.record(score: 300),
      );
    });

    test(
      'should_keep_the_best_record_when_two_results_are_saved_at_once',
      () async {
        // Arrange: the use case the app builds, over the real database.
        final persistence = PersistenceTestApi();

        // Act: neither waits for the other.
        await persistence.whenTwoScoresAreSavedAtOnce(linesHex, 100, 50);

        // Assert
        await persistence.thenTheStoredProgressIs(
          ProfileId.guest,
          linesHex,
          ProgressMother.record(score: 100, at: ProgressMother.now),
        );
      },
    );
  });

  group('D-39', () {
    test(
      'should_let_an_app_exception_through_when_the_unit_throws_it',
      () async {
        // Arrange: only a technical error of the database becomes a
        // PersistenceException.
        const error = NetworkException();
        final persistence = PersistenceTestApi();

        // Act
        await persistence.whenAUnitSavesThenThrows(
          linesHex,
          ProgressMother.record(score: 300),
          error: error,
        );

        // Assert
        persistence.thenTheErrorComesThrough(error);
      },
    );
  });

  group('D-171', () {
    test(
      'should_keep_nothing_when_the_unit_returns_a_left_after_a_write',
      () async {
        // Arrange
        final persistence = PersistenceTestApi();

        // Act
        await persistence.whenAUnitSavesThenAnswers(
          linesHex,
          ProgressMother.record(score: 300),
          const Left(RuleFailure('worse')),
        );

        // Assert
        await persistence.thenNothingIsStoredFor(ProfileId.guest, linesHex);
      },
    );

    test(
      'should_return_the_left_as_it_was_when_the_unit_returns_a_left',
      () async {
        // Arrange: not as a PersistenceFailure.
        final persistence = PersistenceTestApi();

        // Act
        await persistence.whenAUnitSavesThenAnswers(
          linesHex,
          ProgressMother.record(score: 300),
          const Left(RuleFailure('worse')),
        );

        // Assert
        persistence.thenTheUnitReturned(
          const Left<AppFailure, int>(RuleFailure('worse')),
        );
      },
    );

    test('should_return_the_right_when_the_unit_returns_a_right', () async {
      // Arrange
      final persistence = PersistenceTestApi();

      // Act
      await persistence.whenAUnitSavesThenAnswers(
        linesHex,
        ProgressMother.record(score: 300),
        const Right(300),
      );

      // Assert
      persistence.thenTheUnitReturned(const Right<AppFailure, int>(300));
    });

    test('should_keep_the_writes_when_the_unit_returns_a_right', () async {
      // Arrange
      final persistence = PersistenceTestApi();

      // Act
      await persistence.whenAUnitSavesThenAnswers(
        linesHex,
        ProgressMother.record(score: 300),
        const Right(300),
      );

      // Assert
      await persistence.thenTheStoredProgressIs(
        ProfileId.guest,
        linesHex,
        ProgressMother.record(score: 300),
      );
    });

    test(
      'should_undo_only_the_inner_unit_when_a_nested_one_returns_a_left',
      () async {
        // Arrange: the inner unit is a savepoint of the outer transaction.
        final persistence = PersistenceTestApi();

        // Act
        await persistence.whenANestedUnitIsRefused(
          outerGame: linesHex,
          outer: ProgressMother.record(score: 300),
          innerGame: linesSquare,
          inner: ProgressMother.record(score: 500),
          refusal: const RuleFailure('worse'),
        );

        // Assert
        persistence.thenTheUnitReturned(
          const Right<AppFailure, Either<AppFailure, int>>(
            Left(RuleFailure('worse')),
          ),
        );
        await persistence.thenTheStoredProgressIs(
          ProfileId.guest,
          linesHex,
          ProgressMother.record(score: 300),
        );
        await persistence.thenNothingIsStoredFor(ProfileId.guest, linesSquare);
      },
    );
  });
}
