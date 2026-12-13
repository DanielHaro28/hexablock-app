import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The session of the app after the API rejects one (SEC-MOB-04): only the
/// session that was rejected is forgotten, even when another account signs
/// in while the rejection arrives (#371).
void main() {
  final rejected = GuardedSessionStoreTestApi.rejected;
  final other = GuardedSessionStoreTestApi.other;

  group('SEC-MOB-04', () {
    test(
      'should_forget_the_session_when_the_api_rejects_the_one_kept',
      () async {
        // Arrange
        final session = GuardedSessionStoreTestApi().givenTheSession(rejected);

        // Act
        await session.whenTheApiRejects(rejected);

        // Assert
        await session.thenNoSessionIsKept();
      },
    );

    test('should_keep_the_session_when_the_api_rejects_another_one', () async {
      // Arrange: another account signed in after the request went out
      final session = GuardedSessionStoreTestApi().givenTheSession(other);

      // Act
      await session.whenTheApiRejects(rejected);

      // Assert
      await session.thenTheSessionKeptIs(other);
    });

    test('should_keep_the_new_session_when_another_account_signs_in_while_the_rejection_is_handled', () async {
      // Arrange: the device is slow, so the sign-in could slip between
      // reading the session and forgetting it
      final session = GuardedSessionStoreTestApi()
          .givenTheSession(rejected)
          .givenReadingTakesAWhile();

      // Act
      await session.whenAnotherAccountSignsInRightAfterTheApiRejects(
        rejected,
        other,
      );

      // Assert
      await session.thenTheSessionKeptIs(other);
    });
  });

  group('D-174', () {
    test(
      'should_still_forget_the_rejected_session_when_a_write_before_failed',
      () async {
        // Arrange
        final session = GuardedSessionStoreTestApi()
            .givenTheSession(rejected)
            .givenTheNextWriteFails();

        // Act
        await session.whenAWriteFailsAndThenTheApiRejects(other, rejected);

        // Assert
        session.thenTheWriteFailed();
        await session.thenNoSessionIsKept();
      },
    );
  });
}
