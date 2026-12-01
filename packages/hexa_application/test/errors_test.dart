import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

/// The failures of `errors.dart` are value objects, so they are built
/// directly (D-176): a failure is equal to another of its kind with the same
/// values, and only to that one (D-161).
void main() {
  group('D-161', () {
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
          final copy = build();

          // Act
          final equal = copy == failure;
          final sameHash = copy.hashCode == failure.hashCode;

          // Assert
          expect(equal, isTrue);
          expect(sameHash, isTrue);
        },
      );
    }

    final different = <String, (AppFailure, AppFailure)>{
      'network_timeout': (
        const NetworkFailure(timeout: true),
        const NetworkFailure(),
      ),
      'network_retry_after': (
        const NetworkFailure(retryAfter: Duration(seconds: 1)),
        const NetworkFailure(retryAfter: Duration(seconds: 2)),
      ),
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

  group('D-183', () {
    test('should_be_too_many_requests_when_the_server_asked_to_wait', () {
      // Arrange
      const failure = NetworkFailure(retryAfter: Duration(seconds: 60));

      // Act
      final tooManyRequests = failure.tooManyRequests;

      // Assert
      expect(tooManyRequests, isTrue);
    });

    test('should_not_be_too_many_requests_when_there_is_no_connection', () {
      // Arrange
      const failure = NetworkFailure(timeout: true);

      // Act
      final tooManyRequests = failure.tooManyRequests;

      // Assert
      expect(tooManyRequests, isFalse);
    });
  });
}
