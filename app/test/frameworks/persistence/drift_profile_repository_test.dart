import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/persistence_test_api.dart';

/// `DriftProfileRepository` keeps the profiles of the device (ARQ-04 §2).
/// The database creates the guest when it is created, dated
/// [ProgressMother.now] by its clock.
void main() {
  final guest = ProfileMother.guest(at: ProgressMother.now);
  // Only the guest is dated by the database; an account brings its date.
  final account = ProfileMother.account();
  const linesHex = GameKey('hexa-lines', 'hex');
  const fitHex = GameKey('hexa-fit', 'hex');

  group('RN-COM-81', () {
    test('should_seed_guest_as_active_when_database_is_created', () async {
      // Arrange
      final persistence = PersistenceTestApi();

      // Act
      await persistence.whenTheActiveProfileIsRead();

      // Assert
      persistence.thenTheProfileReadIs(guest);
    });

    test('should_return_guest_when_no_profile_is_active', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenNoProfileIsActive();

      // Act
      await persistence.whenTheActiveProfileIsRead();

      // Assert
      persistence.thenTheProfileReadIs(guest);
    });
  });

  group('RN-COM-89', () {
    test(
      'should_switch_active_profile_and_keep_guest_when_account_is_activated',
      () async {
        // Arrange
        final persistence = PersistenceTestApi();

        // Act
        await persistence.whenTheProfileIsActivated(account);

        // Assert
        await persistence.thenTheActiveProfileIs(account);
        await persistence.thenTheGuestIs(guest);
      },
    );

    test('should_keep_stored_account_when_switching_back_to_guest', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenTheActiveProfileIs(account);

      // Act
      await persistence.whenTheGuestIsActivatedAgain();

      // Assert
      await persistence.thenTheActiveProfileIs(guest);
      await persistence.thenTheDeviceKeepsTheProfiles([
        ProfileId.guest,
        account.id,
      ]);
    });
  });

  group('D-39', () {
    test(
      'should_throw_persistence_exception_when_two_profiles_are_active',
      () async {
        // Arrange
        final persistence = PersistenceTestApi().givenTwoProfilesAreActive();

        // Act
        await persistence.whenTheActiveProfileIsRead();

        // Assert
        persistence.thenItFailsWithAPersistenceException();
      },
    );

    test(
      'should_throw_persistence_exception_when_stored_kind_is_unknown',
      () async {
        // Arrange
        final persistence = PersistenceTestApi()
            .givenTheGuestHasAnUnknownKind();

        // Act
        await persistence.whenTheGuestIsRead();

        // Assert
        persistence.thenItFailsWithAPersistenceException();
      },
    );

    test('should_throw_persistence_exception_when_database_fails', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenTheDatabaseIsBroken();

      // Act
      await persistence.whenTheActiveProfileIsRead();

      // Assert
      persistence.thenItFailsWithAPersistenceException();
    });
  });

  group('RNF-35', () {
    test(
      'should_preserve_profile_progress_when_reactivating_existing_profile',
      () async {
        // Arrange
        final record = ProgressMother.record(score: 420);
        final levels = ProgressMother.levels({
          'fit-hex-001': ProgressMother.attempt(stars: 3, timeMs: 12000),
        });
        final persistence = PersistenceTestApi()
            .givenTheActiveProfileIs(account)
            .givenTheProgressWasSaved(account.id, linesHex, record)
            .givenTheProgressWasSaved(account.id, fitHex, levels)
            .givenTheGuestIsActiveAgain();

        // Act: reactivating the account must upsert without triggering
        // CASCADE.
        await persistence.whenTheProfileIsActivated(account);

        // Assert
        await persistence.thenTheStoredProgressIs(account.id, linesHex, record);
        await persistence.thenTheStoredProgressIs(account.id, fitHex, levels);
      },
    );

    test(
      'should_update_display_name_when_activating_existing_account',
      () async {
        // Arrange
        final renamed = ProfileMother.account(displayName: 'Ana Maria');
        final persistence = PersistenceTestApi().givenTheActiveProfileIs(
          account,
        );

        // Act
        await persistence.whenTheProfileIsActivated(renamed);

        // Assert
        await persistence.thenTheActiveProfileIs(renamed);
        await persistence.thenTheDeviceKeepsTheProfiles([
          ProfileId.guest,
          account.id,
        ]);
      },
    );

    test(
      'should_keep_creation_date_and_kind_when_activating_existing_account',
      () async {
        // Arrange: the same id, signed in again with another kind and date.
        // A profile is a value object, so it is built directly (D-176).
        final signedInAgain = Profile(
          id: account.id,
          kind: ProfileKind.guest,
          displayName: account.displayName,
          createdAt: DateTime.utc(2026, 12, 1, 8),
        );
        final persistence = PersistenceTestApi().givenTheActiveProfileIs(
          account,
        );

        // Act
        await persistence.whenTheProfileIsActivated(signedInAgain);

        // Assert
        await persistence.thenTheActiveProfileIs(account);
      },
    );

    test('should_keep_the_avatar_when_the_account_signs_in_again', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenTheActiveProfileIs(account);

      // Act
      await persistence.whenTheAvatarIsChosenBeforeSigningInAgain(
        'avatar-abi-taza',
        account,
      );

      // Assert
      await persistence.thenTheActiveProfileIs(
        Profile(
          id: account.id,
          kind: account.kind,
          displayName: account.displayName,
          createdAt: account.createdAt,
          avatarId: 'avatar-abi-taza',
        ),
      );
    });

    test(
      'should_leave_the_guest_without_avatar_when_the_account_wears_one',
      () async {
        // Arrange
        final persistence = PersistenceTestApi().givenTheActiveProfileIs(
          account,
        );

        // Act
        await persistence.whenTheAvatarIsChosen(account.id, 'avatar-abi-taza');

        // Assert
        await persistence.thenTheGuestWearsNoAvatar();
      },
    );
  });
}
