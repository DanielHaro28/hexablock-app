import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/session_store_test_api.dart';

/// `SecureSessionStore` keeps the account session in the secure storage of
/// the device (SEC-MOB-01) and never throws when it reads it (D-174).
void main() {
  group('SEC-MOB-01', () {
    test('should_read_the_same_session_when_the_app_opens_again', () async {
      // Arrange
      final store = SessionStoreTestApi();

      // Act
      await store.whenTheSessionIsSavedAndReadAgain(SessionMother.of());

      // Assert
      store.thenTheSessionReadIs(SessionMother.of());
    });

    test('should_read_no_session_when_nobody_logged_in', () async {
      // Arrange
      final store = SessionStoreTestApi();

      // Act
      await store.whenTheSessionIsRead();

      // Assert
      store.thenNoSessionIsRead();
    });
  });

  group('SEC-MOB-04', () {
    test('should_read_no_session_when_it_was_cleared', () async {
      // Arrange
      final store = await SessionStoreTestApi().givenTheSessionWasSaved(
        SessionMother.of(),
      );

      // Act
      await store.whenTheSessionIsClearedAndReadAgain();

      // Assert
      store
        ..thenNoSessionIsRead()
        ..thenTheStorageHoldsNoSession();
    });
  });

  group('D-174', () {
    test(
      'should_read_no_session_and_clear_it_when_the_stored_value_is_not_one',
      () async {
        // Arrange: a value that can never be read again
        final store = SessionStoreTestApi().givenTheStoredValueIs('{"token":');

        // Act
        await store.whenTheSessionIsRead();

        // Assert
        store
          ..thenNoSessionIsRead()
          ..thenTheStorageHoldsNoSession();
      },
    );

    test(
      'should_read_no_session_and_clear_it_when_the_expiry_is_not_a_date',
      () async {
        // Arrange
        final store = SessionStoreTestApi().givenTheStoredValueIs(
          '{"accessToken": "test-access-token", "expiresAt": "tomorrow"}',
        );

        // Act
        await store.whenTheSessionIsRead();

        // Assert
        store
          ..thenNoSessionIsRead()
          ..thenTheStorageHoldsNoSession();
      },
    );

    test(
      'should_read_no_session_and_clear_it_when_the_token_is_empty',
      () async {
        // Arrange
        final store = SessionStoreTestApi().givenTheStoredValueIs(
          '{"accessToken": "  ", "expiresAt": "2026-12-14T12:00:00.000Z"}',
        );

        // Act
        await store.whenTheSessionIsRead();

        // Assert
        store
          ..thenNoSessionIsRead()
          ..thenTheStorageHoldsNoSession();
      },
    );

    test(
      'should_read_no_session_and_keep_it_when_the_platform_fails',
      () async {
        // Arrange: a locked keychain may open later
        const stored =
            '{"accessToken": "test-access-token", '
            '"expiresAt": "2026-12-14T12:00:00.000Z"}';
        final store = SessionStoreTestApi()
            .givenTheStoredValueIs(stored)
            .givenReadingFails();

        // Act
        await store.whenTheSessionIsRead();

        // Assert
        store
          ..thenNoSessionIsRead()
          ..thenTheStorageStillHolds(stored);
      },
    );

    test(
      'should_read_the_same_instant_in_utc_when_the_expiry_was_local',
      () async {
        // Arrange
        final local = DateTime(2026, 12, 20, 8, 30);
        final store = SessionStoreTestApi();

        // Act
        await store.whenTheSessionIsSavedAndReadAgain(
          SessionMother.of(at: local),
        );

        // Assert: Session compares the instant and the zone
        store.thenTheSessionReadIs(SessionMother.of(at: local.toUtc()));
      },
    );
  });

  group('D-39', () {
    test('should_throw_a_persistence_error_when_saving_fails', () async {
      // Arrange
      final store = SessionStoreTestApi().givenWritingFails();

      // Act
      await store.whenTheSessionIsSaved(SessionMother.of());

      // Assert
      store.thenAPersistenceErrorIsThrown();
    });

    test('should_throw_a_persistence_error_when_clearing_fails', () async {
      // Arrange
      final store = SessionStoreTestApi().givenWritingFails();

      // Act
      await store.whenTheSessionIsCleared();

      // Assert
      store.thenAPersistenceErrorIsThrown();
    });
  });
}
