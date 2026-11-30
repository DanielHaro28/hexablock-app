import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The order of D-173, from the outside in, is session → logging → metrics
/// → exceptions → use case. It is checked by what is visible, never by the
/// aspects themselves (Khorikov, listings 4.2 to 4.4, p. 72-75):
///
/// - session outside logging and metrics: what it rejects logs only the
///   skip and is not measured (D-40);
/// - logging outside metrics: the warning over the budget falls between the
///   start and the end, and describing is not measured (D-173);
/// - exceptions inside logging and metrics: what the use case throws is
///   logged as failed and is measured (D-161).
///
/// The session and the exceptions are never compared directly: with a store
/// that never throws (D-174) both orders look the same. Their order follows
/// from the others, since the aspects nest in a line.
void main() {
  group('D-161', () {
    test('should_measure_the_use_case_when_it_is_measured', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseTakes(const Duration(milliseconds: 5))
          .givenTheUseCaseIsMeasured();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItIsMeasuredAs(const Duration(milliseconds: 5));
    });

    test('should_measure_the_use_case_when_a_budget_is_given', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseTakes(const Duration(milliseconds: 5))
          .givenTheUseCaseHasTheFrameBudget();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItIsMeasuredAs(const Duration(milliseconds: 5));
    });

    test(
      'should_not_measure_the_use_case_when_nothing_else_is_chosen',
      () async {
        // Arrange
        final aspects = AspectsTestApi();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenNothingIsMeasured();
      },
    );

    test('should_log_the_use_case_when_nothing_else_is_chosen', () async {
      // Arrange
      final aspects = AspectsTestApi();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheLogShows(['Login started', 'Login finished']);
    });

    test('should_return_a_left_when_the_use_case_throws_and_nothing_else_is_chosen', () async {
      // Arrange
      final aspects = AspectsTestApi().givenTheUseCaseThrows(StateError('bug'));

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItFailsWith(const UnexpectedFailure());
    });

    test('should_log_nothing_when_the_use_case_is_not_logged', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsNotLogged()
          .givenTheUseCaseHasTheFrameBudget();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenNothingIsLogged();
    });

    test('should_measure_the_use_case_when_it_is_not_logged', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseTakes(const Duration(milliseconds: 5))
          .givenTheUseCaseIsNotLogged()
          .givenTheUseCaseHasTheFrameBudget();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItIsMeasuredAs(const Duration(milliseconds: 5));
    });

    test('should_log_the_failure_when_the_use_case_throws', () async {
      // Arrange: the exceptions are inside logging, so it gets a Left.
      final aspects = AspectsTestApi().givenTheUseCaseThrows(
        const NetworkException(),
      );

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheLogShows(['Login started', 'Login failed']);
    });

    test('should_measure_the_use_case_when_it_throws', () async {
      // Arrange: the exceptions are inside metrics, so they get a Left.
      final aspects = AspectsTestApi()
          .givenTheUseCaseTakes(const Duration(milliseconds: 3))
          .givenTheUseCaseThrows(const NetworkException())
          .givenTheUseCaseIsMeasured();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItIsMeasuredAs(const Duration(milliseconds: 3));
    });

    test('should_throw_when_the_service_is_already_wrapped', () async {
      // Arrange
      final aspects = AspectsTestApi().givenTheUseCaseIsAlreadyWrapped();

      // Act
      await aspects.whenTheUseCaseIsWrapped();

      // Assert
      aspects.thenTheWrapIsRefused();
    });
  });

  group('D-40', () {
    test('should_not_log_the_use_case_when_the_session_rejects_it', () async {
      // Arrange: the session is outside logging, so only its skip is
      // logged.
      final aspects = AspectsTestApi().givenTheUseCaseRequiresASession();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheLogShows(['Login skipped']);
    });

    test(
      'should_not_measure_the_use_case_when_the_session_rejects_it',
      () async {
        // Arrange: the session is outside metrics.
        final aspects = AspectsTestApi()
            .givenTheUseCaseRequiresASession()
            .givenTheUseCaseIsMeasured();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenNothingIsMeasured();
      },
    );

    test(
      'should_log_and_measure_the_use_case_when_the_session_is_valid',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheUseCaseRequiresASession()
            .givenTheUseCaseIsMeasured()
            .givenThePlayerIsSignedIn();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects
          ..thenTheLogShows(['Login started', 'Login finished'])
          ..thenItIsMeasuredOnce();
      },
    );

    test('should_not_check_the_session_when_it_is_not_required', () async {
      // Arrange: nobody is signed in.
      final aspects = AspectsTestApi();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItSucceeds();
    });

    test('should_throw_when_it_requires_a_session_without_a_store', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheChainHasNoSessionStore()
          .givenTheUseCaseRequiresASession();

      // Act
      await aspects.whenTheUseCaseIsWrapped();

      // Assert
      aspects.thenTheWrapIsRefused();
    });
  });

  group('D-173', () {
    test(
      'should_warn_over_the_budget_between_the_start_and_the_end_of_the_log',
      () async {
        // Arrange: logging is outside metrics.
        final aspects = AspectsTestApi()
            .givenTheUseCaseTakes(const Duration(milliseconds: 17))
            .givenTheUseCaseHasTheFrameBudget();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenTheLogShows([
          'Login started',
          'Login over budget',
          'Login finished',
        ]);
      },
    );

    test(
      'should_not_count_the_description_of_the_log_when_measuring',
      () async {
        // Arrange: describing the command and the result takes 20 ms in all,
        // the use case 1 ms.
        final aspects = AspectsTestApi()
            .givenTheUseCaseTakes(const Duration(milliseconds: 1))
            .givenTheUseCaseHasTheFrameBudget()
            .givenTheChainIsVerbose()
            .givenDescribingTakes(const Duration(milliseconds: 10));

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects
          ..thenItIsMeasuredAs(const Duration(milliseconds: 1))
          ..thenTheLogShows(['Login started', 'Login finished']);
      },
    );
  });

  group('RNF-31', () {
    test('should_warn_over_the_budget_when_the_chain_measures', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseTakes(const Duration(milliseconds: 17))
          .givenTheUseCaseIsNotLogged()
          .givenTheUseCaseHasTheFrameBudget();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheLogShows(['Login over budget']);
    });
  });

  group('SEC-MOB-05', () {
    test('should_log_the_description_when_verbose', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheChainIsVerbose()
          .givenTheUseCaseIsDescribed();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheStartIsLoggedWithTheRedactedCommand();
    });

    test('should_not_log_the_description_when_not_verbose', () async {
      // Arrange
      final aspects = AspectsTestApi().givenTheUseCaseIsDescribed();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheStartIsLoggedWithoutDetails();
    });
  });

  group('RNF-10', () {
    test(
      'should_log_a_generic_game_use_case_when_wrapped_without_changes',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheUseCaseAppliesTheMovesOfAGame()
            .givenTheUseCaseHasTheFrameBudget();

        // Act
        await aspects.whenThePlayerPlays(0);

        // Assert
        aspects
          ..thenTheMoveIsAccepted()
          ..thenTheLogShows(['ApplyMove started', 'ApplyMove finished'])
          ..thenItIsMeasuredOnce();
      },
    );
  });
}
