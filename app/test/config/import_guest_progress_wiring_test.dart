import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/presentation/sync/sync_cubit.dart';

import '../support/progress_json_mother.dart';
import '../support/sync_wiring_test_api.dart';

/// The import of the guest's progress as the app wires it (API-06,
/// RN-COM-88, D-225, D-226): the import that `registerDependencies`
/// registers, with the rule of the best attempt of each variant, and then
/// `SyncProgress`, over the real gateway and Drift.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('E-COM-2', () {
    test('should_keep_the_consolidated_progress_of_the_example_when_the'
        '_guest_progress_is_imported', () async {
      // Arrange
      final app = SyncWiringTestApi()
          .givenTheAccountIsSignedIn()
          .givenTheAccountHasConfirmedTheJson(
            ProgressJsonMother.fitOnTheServer(),
          )
          .givenTheGuestSavedTheJson(ProgressJsonMother.fitOnTheDevice())
          .givenTheServerAnswers(ProgressJsonMother.fitAnswer(['fit-hex-003']));

      // Act
      await app.whenTheGuestProgressIsImported();

      // Assert
      app.thenTheImportTook(1, saved: 1);
      await app.thenTheAccountHasTheJson(ProgressJsonMother.fitConsolidated());
      await app.thenTheGuestHasNoProgress();
    });
  });

  group('RN-COM-88', () {
    test('should_send_only_the_level_the_account_took_from_the_guest_when_it'
        '_is_imported', () async {
      // Arrange
      final app = SyncWiringTestApi()
          .givenTheAccountIsSignedIn()
          .givenTheAccountHasConfirmedTheJson(
            ProgressJsonMother.fitOnTheServer(),
          )
          .givenTheGuestSavedTheJson(ProgressJsonMother.fitOnTheDevice())
          .givenTheServerAnswers(ProgressJsonMother.fitAnswer(['fit-hex-003']));

      // Act
      await app.whenTheGuestProgressIsImported();

      // Assert
      app
        ..thenTheRequestsWentTo(['/v1/me/progress/hexa-fit'])
        ..thenTheSyncShows(
          const SyncFinished(SyncReport(sent: 1, confirmed: 1)),
        );
      await app.thenTheQueueIsEmpty();
    });
  });

  group('RN-COM-88', () {
    test('should_say_the_guest_has_progress_when_the_app_asks_after_it'
        '_played', () async {
      // Arrange
      final app = SyncWiringTestApi()
          .givenTheAccountIsSignedIn()
          .givenTheGuestSavedTheJson(ProgressJsonMother.fitOnTheDevice());

      // Act
      await app.whenItAsksWhetherTheGuestHasProgress();

      // Assert
      app.thenTheGuestHasProgress(has: true);
    });

    test('should_keep_each_registration_when_other_use_cases_without'
        '_parameters_are_registered', () async {
      // Arrange
      final app = SyncWiringTestApi();

      // Act
      await app.whenOtherUseCasesWithoutParametersAreRegistered();

      // Assert
      app.thenEachUseCaseKeepsItsOwnRegistration();
    });
  });

  group('D-174', () {
    test('should_keep_the_guest_progress_when_there_is_no_session', () async {
      // Arrange
      final app = SyncWiringTestApi().givenTheGuestSavedTheJson(
        ProgressJsonMother.fitOnTheDevice(),
      );

      // Act
      await app.whenTheGuestProgressIsImported();

      // Assert
      app.thenTheImportAsksToSignIn();
      await app.thenTheGuestHasTheJson(ProgressJsonMother.fitOnTheDevice());
    });
  });
}
