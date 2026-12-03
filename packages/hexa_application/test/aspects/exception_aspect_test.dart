import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `ExceptionAspect` turns what a use case throws into a `Left` (D-161),
/// seen through `AspectChain`. The tests that look at its own log line
/// leave the use case unlogged, so that line is the only one.
void main() {
  group('D-161', () {
    test(
      'should_return_the_right_unchanged_when_the_service_succeeds',
      () async {
        // Arrange
        final aspects = AspectsTestApi().givenTheUseCaseIsNotLogged();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenItSucceeds();
      },
    );

    test(
      'should_return_the_left_unchanged_when_the_service_returns_a_failure',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheUseCaseFailsWith(const RuleFailure('no-saved-game'))
            .givenTheUseCaseIsNotLogged();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenItFailsWith(const RuleFailure('no-saved-game'));
      },
    );

    test(
      'should_log_the_error_type_and_stack_when_the_error_is_unexpected',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheUseCaseThrows(StateError('bug'))
            .givenTheUseCaseIsNotLogged();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects
          ..thenTheLogShows(['Login unexpected error'])
          ..thenTheUnexpectedErrorIsLoggedWithItsTypeAndStack('StateError');
      },
    );

    test(
      'should_log_nothing_when_the_service_throws_an_app_exception',
      () async {
        // Arrange: when it is logged, the logging aspect logs the Left.
        final aspects = AspectsTestApi()
            .givenTheUseCaseThrows(const PersistenceException())
            .givenTheUseCaseIsNotLogged();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenNothingIsLogged();
      },
    );

    final thrown = <String, (Object, AppFailure)>{
      'network': (const NetworkException(), const NetworkFailure()),
      'network_timeout': (
        const NetworkException(timeout: true),
        const NetworkFailure(timeout: true),
      ),
      'too_many_requests': (
        const NetworkException(retryAfter: Duration(seconds: 2)),
        const NetworkFailure(retryAfter: Duration(seconds: 2)),
      ),
      'session_expired': (
        const SessionExpiredException(),
        const SessionFailure(expired: true),
      ),
      'conflict': (
        const ConflictException('email-taken'),
        const ConflictFailure('email-taken'),
      ),
      'validation': (
        const ValidationException({'/email': 'format'}),
        const ValidationFailure({'/email': 'format'}),
      ),
      'persistence': (const PersistenceException(), const PersistenceFailure()),
      'unexpected': (StateError('bug'), const UnexpectedFailure()),
    };
    for (final MapEntry(key: name, value: (error, failure)) in thrown.entries) {
      test(
        'should_return_the_matching_left_when_the_service_throws_$name',
        () async {
          // Arrange
          final aspects = AspectsTestApi()
              .givenTheUseCaseThrows(error)
              .givenTheUseCaseIsNotLogged();

          // Act
          await aspects.whenTheUseCaseRuns();

          // Assert
          aspects.thenItFailsWith(failure);
        },
      );
    }
  });
}
