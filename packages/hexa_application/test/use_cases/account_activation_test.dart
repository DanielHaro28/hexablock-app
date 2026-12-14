import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// Signing in and registering change who plays the same way (#371): the
/// same sequence, with the same failures, for both commands. Each command
/// keeps its own validation and request, tested in its own file.
void main() {
  final commands = [
    (
      name: 'signs_in',
      accepts: (AccountTestApi api) => api.givenTheApiSignsTheAccountIn(),
      act: (AccountTestApi api) => api.whenThePlayerSignsIn(),
    ),
    (
      name: 'registers',
      accepts: (AccountTestApi api) => api.givenTheApiCreatesTheAccount(),
      act: (AccountTestApi api) => api.whenThePlayerRegisters(),
    ),
  ];

  for (final command in commands) {
    group('D-236', () {
      test(
        'should_let_the_error_through_when_the_session_left_cannot_be_forgotten_and_the_player_${command.name}',
        () async {
          // Arrange: a session of another account was left, and the
          // secure storage fails
          final account = command
              .accepts(AccountTestApi().givenASessionIsLeftOnTheDevice())
              .givenTheSessionCannotChange();

          // Act
          await command.act(account);

          // Assert
          account.thenTheRefusalComesThrough(const PersistenceException());
        },
      );

      test(
        'should_keep_the_guest_playing_when_the_session_left_cannot_be_forgotten_and_the_player_${command.name}',
        () async {
          // Arrange: the profile is never activated with a session that is
          // not its own (SEC-MOB-01)
          final account = command
              .accepts(AccountTestApi().givenASessionIsLeftOnTheDevice())
              .givenTheSessionCannotChange();

          // Act
          await command.act(account);

          // Assert
          await account.thenTheActiveProfileIs(ProfileMother.guest());
        },
      );
    });

    group('D-174', () {
      test(
        'should_let_the_error_through_when_the_new_session_cannot_be_kept_and_the_player_${command.name}',
        () async {
          // Arrange
          final account = command
              .accepts(AccountTestApi())
              .givenTheSessionCannotBeKept();

          // Act
          await command.act(account);

          // Assert
          account.thenTheRefusalComesThrough(const PersistenceException());
        },
      );

      test(
        'should_keep_no_session_when_the_new_session_cannot_be_kept_and_the_player_${command.name}',
        () async {
          // Arrange: the app then asks to sign in before it syncs
          final account = command
              .accepts(AccountTestApi().givenASessionIsLeftOnTheDevice())
              .givenTheSessionCannotBeKept();

          // Act
          await command.act(account);

          // Assert
          account.thenNoSessionIsKept();
        },
      );
    });

    group('RF-71', () {
      test(
        'should_keep_the_date_of_the_profile_when_the_account_was_on_the_device_and_the_player_${command.name}',
        () async {
          // Arrange
          final before = DateTime.utc(2026, 11, 2);
          final account = command.accepts(
            AccountTestApi().givenTheDeviceHas(
              ProfileMother.account(at: before),
            ),
          );

          // Act
          await command.act(account);

          // Assert
          account.thenThePlayerPlaysAs(ProfileMother.account(at: before));
        },
      );
    });
  }
}
