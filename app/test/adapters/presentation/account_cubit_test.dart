import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/account/account_state.dart';

import '../../support/account_cubit_test_api.dart';

void main() {
  group('RF-70', () {
    test('should_activate_the_account_when_the_data_is_valid', () async {
      // Arrange
      final account = AccountCubitTestApi()..givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerSends();

      // Assert
      await account.thenTheAccountIsActive();
      account
        ..thenTheFieldsSay(const {})
        ..thenTheFailureIs(null);
    });

    test('should_clear_the_last_errors_when_the_player_sends_again', () async {
      // Arrange
      final account = AccountCubitTestApi();

      // Act
      await account.whenThePlayerSendsAgainAfterARefusal();

      // Assert
      account.thenTheFieldsSay(const {});
      await account.thenTheAccountIsActive();
    });
  });

  group('SEC-MOB-01', () {
    test('should_keep_the_session_when_the_account_is_created', () async {
      // Arrange
      final account = AccountCubitTestApi()..givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerSends();

      // Assert
      account.thenTheSessionIsKept();
    });
  });

  group('SEC-API-02', () {
    test('should_say_too_short_without_sending_when_the_password_has_14_characters', () async {
      // Arrange
      final account = AccountCubitTestApi()..givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerSends(password: AccountMother.passwordOf(14));

      // Assert
      account
        ..thenTheFieldsSay(const {AccountField.password: 'too-short'})
        ..thenNothingWasSent();
      await account.thenThePlayerIsStillTheGuest();
    });

    test(
      'should_say_too_common_next_to_the_password_when_the_api_refuses_it',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiRefuses(const {'/password': 'too-common'});

        // Act
        await account.whenThePlayerSends();

        // Assert
        account
          ..thenTheFieldsSay(const {AccountField.password: 'too-common'})
          ..thenTheFailureIs(null);
        await account.thenThePlayerIsStillTheGuest();
      },
    );
  });

  group('RN-COM-109', () {
    test(
      'should_say_the_name_is_taken_next_to_the_name_when_the_api_answers_409',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiAnswersTaken('display-name-taken');

        // Act
        await account.whenThePlayerSends();

        // Assert
        account
          ..thenTheFieldsSay(const {
            AccountField.displayName: 'display-name-taken',
          })
          ..thenTheFailureIs(null);
      },
    );

    test('should_say_the_email_is_taken_next_to_the_email_when_the_api_answers_409', () async {
      // Arrange
      final account = AccountCubitTestApi()
        ..givenTheApiAnswersTaken('email-taken');

      // Act
      await account.whenThePlayerSends();

      // Assert
      account
        ..thenTheFieldsSay(const {AccountField.email: 'email-taken'})
        ..thenTheFailureIs(null);
    });

    test(
      'should_show_each_invalid_field_next_to_it_when_the_api_answers_400',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiRefuses(const {
            '/displayName': 'invalid-format',
            '/email': 'invalid-format',
          });

        // Act
        await account.whenThePlayerSends();

        // Assert
        account
          ..thenTheFieldsSay(const {
            AccountField.displayName: 'invalid-format',
            AccountField.email: 'invalid-format',
          })
          ..thenTheFailureIs(null);
      },
    );

    test(
      'should_show_a_general_failure_when_the_api_refuses_no_known_field',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiRefuses(const {'': 'invalid-request'});

        // Act
        await account.whenThePlayerSends();

        // Assert
        account
          ..thenTheFieldsSay(const {})
          ..thenTheFailureIs(const ValidationFailure({'': 'invalid-request'}));
      },
    );
  });

  group('RF-75', () {
    test(
      'should_not_let_the_player_send_when_there_is_no_connection',
      () async {
        // Arrange
        final account = AccountCubitTestApi()..givenThereIsNoConnection();

        // Act
        await account.whenTheScreenOpens();

        // Assert
        account.thenThePlayerCanSend(can: false);
        await account.thenThePlayerIsStillTheGuest();
      },
    );

    test(
      'should_ignore_the_form_when_the_player_sends_it_without_connection',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenThereIsNoConnection()
          ..givenTheApiCreatesTheAccount();

        // Act
        await account.whenThePlayerSends();

        // Assert
        account.thenNothingWasSent();
        await account.thenThePlayerIsStillTheGuest();
      },
    );

    test('should_let_the_player_send_when_the_connection_comes_back', () async {
      // Arrange
      final account = AccountCubitTestApi()..givenThereIsNoConnection();

      // Act
      await account.whenTheConnectionComesBack();

      // Assert
      account.thenThePlayerCanSend(can: true);
    });

    test('should_say_there_is_no_connection_and_keep_the_guest_when_the_request_fails', () async {
      // Arrange
      final account = AccountCubitTestApi()..givenTheRequestDoesNotGetThrough();

      // Act
      await account.whenThePlayerSends();

      // Assert
      account
        ..thenTheFailureIs(const NetworkFailure())
        ..thenThePlayerCanSend(can: true);
      await account.thenThePlayerIsStillTheGuest();
    });
  });

  group('D-183', () {
    test('should_say_too_many_attempts_when_the_api_answers_429', () async {
      // Arrange
      final account = AccountCubitTestApi()..givenTheApiAsksToWait();

      // Act
      await account.whenThePlayerSends();

      // Assert
      account.thenTheFailureIs(
        const NetworkFailure(retryAfter: Duration(seconds: 30)),
      );
    });
  });

  group('RF-71', () {
    test('should_open_on_the_sign_in_tab', () async {
      // Arrange
      final account = AccountCubitTestApi();

      // Act
      await account.whenTheScreenOpens();

      // Assert
      account.thenTheTabIs(AccountMode.signIn);
    });

    test(
      'should_activate_the_account_when_the_credentials_are_right',
      () async {
        // Arrange
        final account = AccountCubitTestApi()..givenTheApiSignsTheAccountIn();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        await account.thenTheAccountIsActive();
        account
          ..thenTheFieldsSay(const {})
          ..thenTheFailureIs(null)
          ..thenThePlayerCanSend(can: false);
      },
    );

    test('should_not_send_when_there_is_no_connection', () async {
      // Arrange
      final account = AccountCubitTestApi()
        ..givenTheApiSignsTheAccountIn()
        ..givenThereIsNoConnection();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenNothingWasSent();
      await account.thenThePlayerIsStillTheGuest();
    });

    test('should_clear_the_last_failure_when_the_player_changes_tab', () async {
      // Arrange
      final account = AccountCubitTestApi();

      // Act
      await account.whenThePlayerChangesTabAfterARefusal();

      // Assert
      account
        ..thenTheTabIs(AccountMode.create)
        ..thenTheFailureIs(null)
        ..thenTheFieldsSay(const {});
    });
  });

  group('SEC-MOB-01', () {
    test('should_keep_the_session_when_the_account_signs_in', () async {
      // Arrange
      final account = AccountCubitTestApi()..givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenTheSessionIsKept();
    });
  });

  group('D-210', () {
    test('should_refuse_the_whole_form_without_naming_a_field_when_the_credentials_are_wrong', () async {
      // Arrange
      final account = AccountCubitTestApi()..givenTheApiRefusesTheCredentials();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account
        ..thenTheFieldsSay(const {})
        ..thenTheFailureIs(const ValidationFailure({'': 'invalid-credentials'}))
        ..thenThePlayerCanSend(can: true);
      await account.thenThePlayerIsStillTheGuest();
    });
  });

  group('D-237', () {
    test(
      'should_say_signed_in_without_sending_when_another_account_has_a_session',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenAnotherAccountIsSignedIn();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        account
          ..thenTheFailureIs(const RuleFailure(SignInRule.signedIn))
          ..thenNothingWasSent();
      },
    );

    test('should_send_once_when_the_player_taps_twice_at_once', () async {
      // Arrange
      final account = AccountCubitTestApi()..givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsInTwiceAtOnce();

      // Assert
      account.thenTheApiWasAskedToSignIn(times: 1);
    });
  });

  group('SEC-MOB-04', () {
    test(
      'should_sign_in_again_when_the_api_rejected_the_session_of_the_account',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenTheApiRejectedTheSessionOfTheAccount();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        await account.thenTheAccountIsActive();
        account.thenTheSessionIsKept();
      },
    );
  });

  group('RN-COM-87', () {
    test('should_sign_in_again_when_the_session_expired', () async {
      // Arrange
      final account = AccountCubitTestApi()
        ..givenTheApiSignsTheAccountIn()
        ..givenTheSessionOfTheAccountExpired();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      await account.thenTheAccountIsActive();
      account.thenTheSessionIsKept();
    });
  });

  group('RF-73', () {
    test(
      'should_ask_to_import_guest_progress_when_signing_in_with_guest_progress',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        await account.thenTheAccountIsActive();
        account
          ..thenTheGuestImportIsAsked(asked: true)
          ..thenTheScreenIsDone(done: false);
      },
    );

    test('should_ask_to_import_guest_progress_when_creating_an_account_with_guest_progress', () async {
      // Arrange
      final account = AccountCubitTestApi()
        ..givenTheApiCreatesTheAccount()
        ..givenTheGuestHasProgress();

      // Act
      await account.whenThePlayerSends();

      // Assert
      await account.thenTheAccountIsActive();
      account
        ..thenTheGuestImportIsAsked(asked: true)
        ..thenTheScreenIsDone(done: false);
    });

    test(
      'should_finish_without_asking_when_the_guest_has_no_progress',
      () async {
        // Arrange
        final account = AccountCubitTestApi()..givenTheApiSignsTheAccountIn();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        await account.thenTheAccountIsActive();
        account
          ..thenTheGuestImportIsAsked(asked: false)
          ..thenTheScreenIsDone(done: true);
      },
    );

    test(
      'should_finish_without_asking_when_checking_guest_progress_fails',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress()
          ..givenCheckingGuestProgressFails();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        await account.thenTheAccountIsActive();
        account
          ..thenTheGuestImportIsAsked(asked: false)
          ..thenTheScreenIsDone(done: true);
        await account.thenTheGuestStillHasItsProgress();
      },
    );
  });

  group('RN-COM-83', () {
    test('should_consolidate_clear_guest_sync_and_finish_when_the_player_accepts_import', () async {
      // Arrange
      final account = AccountCubitTestApi()
        ..givenTheApiSignsTheAccountIn()
        ..givenTheGuestHasProgress();

      // Act
      await account.whenThePlayerSignsInAndImportsGuestProgress();

      // Assert
      await account.thenTheAccountHasTheGuestProgress();
      await account.thenTheGuestHasNoProgress();
      account
        ..thenASyncWasAsked(asked: true)
        ..thenTheGuestImportIsAsked(asked: false)
        ..thenTheScreenIsDone(done: true);
    });
  });

  group('RN-COM-88', () {
    test(
      'should_keep_guest_progress_and_finish_when_the_player_declines_import',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await account.whenThePlayerSignsInAndSkipsGuestImport();

        // Assert
        await account.thenTheGuestStillHasItsProgress();
        account
          ..thenASyncWasAsked(asked: false)
          ..thenTheGuestImportIsAsked(asked: false)
          ..thenTheScreenIsDone(done: true);
      },
    );

    test(
      'should_not_import_twice_when_accept_is_tapped_twice_at_once',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress()
          ..givenImportingTakesItsTime();

        // Act
        await account.whenThePlayerImportsGuestProgressTwiceAtOnce();

        // Assert
        account
          ..thenTheImportRan(times: 1)
          ..thenTheScreenIsDone(done: true);
      },
    );

    test(
      'should_stay_asking_with_the_failure_when_importing_guest_progress_fails',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress()
          ..givenImportingGuestProgressFails();

        // Act
        await account.whenThePlayerSignsInAndImportsGuestProgress();

        // Assert
        account
          ..thenTheGuestImportIsAsked(asked: true)
          ..thenTheScreenIsDone(done: false)
          ..thenTheGuestImportFailedWith(const PersistenceFailure());
        await account.thenTheGuestStillHasItsProgress();
      },
    );

    test(
      'should_import_and_finish_when_the_player_retries_after_a_failure',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await account.whenThePlayerRetriesGuestImportAfterAFailure();

        // Assert
        await account.thenTheAccountHasTheGuestProgress();
        await account.thenTheGuestHasNoProgress();
        account
          ..thenTheGuestImportFailedWith(null)
          ..thenTheScreenIsDone(done: true);
      },
    );

    test(
      'should_ignore_skip_while_importing_guest_progress',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress()
          ..givenImportingTakesItsTime();

        // Act
        await account.whenThePlayerTriesToSkipWhileImporting();

        // Assert
        await account.thenTheAccountHasTheGuestProgress();
        await account.thenTheGuestHasNoProgress();
        account
          ..thenTheImportRan(times: 1)
          ..thenTheScreenIsDone(done: true);
      },
    );

    test(
      'should_preserve_guest_import_sheet_when_connectivity_changes',
      () async {
        // Arrange
        final account = AccountCubitTestApi()
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await account.whenConnectivityChangesWhileAskingGuestImport();

        // Assert
        account
          ..thenTheGuestImportIsAsked(asked: true)
          ..thenTheScreenIsDone(done: false);
      },
    );
  });
}
