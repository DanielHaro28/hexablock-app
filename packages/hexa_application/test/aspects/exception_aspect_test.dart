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

    // The failures are value objects, so they are built directly (D-176).
    // Each one is built twice and not as a constant, so the two are equal
    // without being the same object.
    final failures = <String, AppFailure Function()>{
      // ignore: prefer_const_constructors
      'network': () => NetworkFailure(),
      // ignore: prefer_const_constructors
      'session': () => SessionFailure(expired: true),
      // ignore: prefer_const_constructors
      'conflict': () => ConflictFailure('email-taken'),
      // ignore: prefer_const_constructors, prefer_const_literals_to_create_immutables
      'validation': () => ValidationFailure({'/email': 'format'}),
      // ignore: prefer_const_constructors
      'persistence': () => PersistenceFailure(),
      // ignore: prefer_const_constructors
      'rule': () => RuleFailure('no-saved-game'),
      // ignore: prefer_const_constructors
      'unexpected': () => UnexpectedFailure(),
    };
    for (final MapEntry(key: name, value: build) in failures.entries) {
      test(
        'should_give_equal_${name}_failures_the_same_hash_when_compared',
        () {
          // Arrange
          final failure = build();

          // Act
          final copy = build();

          // Assert
          expect(copy, failure);
          expect(copy.hashCode, failure.hashCode);
        },
      );
    }

    final different = <String, (AppFailure, AppFailure)>{
      'session': (
        const SessionFailure(expired: true),
        const SessionFailure(expired: false),
      ),
      'conflict': (
        const ConflictFailure('email-taken'),
        const ConflictFailure('name-taken'),
      ),
      'validation': (
        const ValidationFailure({'/email': 'format'}),
        const ValidationFailure({'/email': 'required'}),
      ),
      'rule': (
        const RuleFailure('no-saved-game'),
        const RuleFailure('level-locked'),
      ),
    };
    for (final MapEntry(key: name, value: pair) in different.entries) {
      test('should_tell_${name}_failures_apart_when_their_values_differ', () {
        // Arrange: two failures of the same kind with different values.
        final (failure, other) = pair;

        // Act
        final equal = failure == other;

        // Assert
        expect(equal, isFalse);
      });
    }
  });
}
