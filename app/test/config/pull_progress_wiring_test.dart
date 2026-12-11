import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/presentation/sync/sync_cubit.dart';

import '../support/progress_json_mother.dart';
import '../support/sync_wiring_test_api.dart';
import '../support/wallet_json_mother.dart';

/// The download of the progress at sign-in as the app wires it (API-03,
/// RN-COM-90, D-213, D-224): the `Login` that `registerDependencies`
/// registers, `PullProgress` with the rule of the best attempt of each
/// variant, and then `SyncProgress`, over the real gateway and Drift.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('E-COM-2', () {
    test('should_keep_the_consolidated_progress_of_the_example_when_the'
        '_account_signs_in', () async {
      // Arrange
      final app = SyncWiringTestApi()
          .givenTheAccountSavedTheJson(ProgressJsonMother.fitOnTheDevice())
          .givenTheServerKeepsAtSignIn(ProgressJsonMother.fitOnTheServer())
          .givenTheServerAnswers(ProgressJsonMother.fitAnswer(['fit-hex-003']));

      // Act
      await app.whenTheAccountSignsIn();

      // Assert
      await app.thenTheAccountHasTheJson(ProgressJsonMother.fitConsolidated());
    });
  });

  group('RN-COM-90', () {
    test('should_send_only_the_level_the_server_lacks_after_the_download_when'
        '_the_account_signs_in', () async {
      // Arrange
      final app = SyncWiringTestApi()
          .givenTheAccountSavedTheJson(ProgressJsonMother.fitOnTheDevice())
          .givenTheServerKeepsAtSignIn(ProgressJsonMother.fitOnTheServer())
          .givenTheServerAnswers(ProgressJsonMother.fitAnswer(['fit-hex-003']));

      // Act
      await app.whenTheAccountSignsIn();

      // Assert
      app
        ..thenTheRequestsWentTo([
          '/v1/auth/login',
          '/v1/me/progress',
          '/v1/me/wallet',
          '/v1/me/progress/hexa-fit',
        ])
        ..thenTheSyncShows(
          const SyncFinished(SyncReport(sent: 1, confirmed: 1)),
        );
      await app.thenTheQueueIsEmpty();
    });
  });

  group('RN-ECO-34', () {
    test(
      'should_keep_the_spend_history_of_the_server_when_the_account_signs_in',
      () async {
        // Arrange
        final app = SyncWiringTestApi()
            .givenTheServerKeepsAtSignIn(
              ProgressJsonMother.fitOnTheServer(),
              wallet: WalletJsonMother.ecoTwo(),
            )
            .givenTheServerAnswers(ProgressJsonMother.fitAnswer([]));

        // Act
        await app.whenTheAccountSignsIn();

        // Assert
        await app.thenTheAccountSpendHistoryIs(
          WalletJsonMother.ecoTwoWallet().history,
        );
      },
    );
  });

  group('D-224', () {
    test('should_sign_in_and_keep_the_device_progress_when_the_download'
        '_fails', () async {
      // Arrange
      final app = SyncWiringTestApi()
          .givenTheAccountSavedTheJson(ProgressJsonMother.fitOnTheDevice())
          .givenTheNetworkFailsAfterTheSignIn();

      // Act
      await app.whenTheAccountSignsIn();

      // Assert
      app.thenTheAccountSignedIn();
      await app.thenTheAccountHasTheJson(ProgressJsonMother.fitOnTheDevice());
    });
  });
}
