import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `SessionAspect` lets a use case run only with a valid account session
/// (D-40, D-174) and logs what it rejects (D-175), seen through
/// `AspectChain`.
void main() {
  group('D-40', () {
    test('should_run_the_use_case_when_the_session_is_valid', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseRequiresASession()
          .givenThePlayerIsSignedIn();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert: only the use case returns the token.
      aspects.thenItSucceeds();
    });

    test('should_not_run_the_use_case_when_there_is_no_session', () async {
      // Arrange
      final aspects = AspectsTestApi().givenTheUseCaseRequiresASession();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheUseCaseDidNotRun();
    });

    test('should_not_run_the_use_case_when_the_session_expired', () async {
      // Arrange: a session that expires right now already counts as expired.
      final aspects = AspectsTestApi()
          .givenTheUseCaseRequiresASession()
          .givenThePlayerIsSignedIn(validFor: const Duration(hours: 1))
          .givenTimePassed(const Duration(hours: 1));

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheUseCaseDidNotRun();
    });
  });

  group('D-174', () {
    test('should_see_a_session_written_after_wrapping_when_it_runs', () async {
      // Arrange: the session is read before each run.
      final aspects = AspectsTestApi()
          .givenTheUseCaseRequiresASession()
          .givenThePlayerSignsInAfterTheUseCaseIsWrapped();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItSucceeds();
    });

    test(
      'should_return_a_session_failure_not_expired_when_there_is_no_session',
      () async {
        // Arrange
        final aspects = AspectsTestApi().givenTheUseCaseRequiresASession();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenItFailsWith(const SessionFailure(expired: false));
      },
    );

    test(
      'should_return_a_session_failure_expired_when_the_session_expired',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheUseCaseRequiresASession()
            .givenThePlayerIsSignedIn(validFor: const Duration(hours: 1))
            .givenTimePassed(const Duration(hours: 2));

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenItFailsWith(const SessionFailure(expired: true));
      },
    );

    test('should_keep_an_expired_session_when_it_rejects_it', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseRequiresASession()
          .givenThePlayerIsSignedIn(validFor: const Duration(hours: 1))
          .givenTimePassed(const Duration(hours: 2));

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheSessionIsKept();
    });
  });

  group('D-175', () {
    test('should_log_a_skipped_warning_when_the_session_is_missing', () async {
      // Arrange
      final aspects = AspectsTestApi().givenTheUseCaseRequiresASession();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheSkipIsLoggedAsAWarningWith({
        'failure': 'session',
        'expired': false,
      });
    });

    test('should_log_a_skipped_warning_when_the_session_is_expired', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseRequiresASession()
          .givenThePlayerIsSignedIn(validFor: const Duration(hours: 1))
          .givenTimePassed(const Duration(hours: 1));

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheSkipIsLoggedAsAWarningWith({
        'failure': 'session',
        'expired': true,
      });
    });

    test('should_log_nothing_when_the_session_is_valid', () async {
      // Arrange: not logged, so a line could only come from the session.
      final aspects = AspectsTestApi()
          .givenTheUseCaseRequiresASession()
          .givenTheUseCaseIsNotLogged()
          .givenThePlayerIsSignedIn();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenNothingIsLogged();
    });
  });

  group('SEC-WEB-06', () {
    test('should_not_log_the_token_when_it_rejects_the_session', () async {
      // Arrange: the session holds the token, and a verbose chain is the
      // worst case.
      final aspects = AspectsTestApi()
          .givenTheUseCaseRequiresASession()
          .givenTheChainIsVerbose()
          .givenThePlayerIsSignedIn(validFor: const Duration(hours: 1))
          .givenTimePassed(const Duration(hours: 1));

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenNoSecretIsLogged();
    });
  });
}
