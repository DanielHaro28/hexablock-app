import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/sync/sync_cubit.dart';

import '../support/sync_wiring_test_api.dart';

/// The sync of the progress as `registerDependencies` wires it (API-03):
/// the real client, gateway, outbox, aspects and database.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const lines = GameKey('hexa-lines', 'hex');
  final record = ProgressMother.record(
    score: 1240,
    at: DateTime.utc(2026, 11, 12, 18, 30),
  );
  final serverRecord = {
    'gameId': 'hexa-lines',
    'sections': {
      'hex': {
        'kind': 'highScore',
        'best': {'score': 1500, 'achievedAt': '2026-11-11T10:00:00Z'},
      },
    },
  };

  group('RN-COM-86', () {
    test(
      'should_keep_what_the_server_consolidated_when_the_account_syncs',
      () async {
        // Arrange
        final sync = SyncWiringTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheAccountSaved(lines, record)
            .givenTheServerAnswers(serverRecord);

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync
          ..thenTheRequestWentTo('/v1/me/progress/hexa-lines')
          ..thenTheReportIs(const SyncReport(sent: 1, confirmed: 1));
        await sync.thenTheAccountHas(
          lines,
          ProgressMother.record(
            score: 1500,
            at: DateTime.utc(2026, 11, 11, 10),
          ),
        );
      },
    );
  });

  group('API-08', () {
    test(
      'should_send_what_was_saved_offline_when_the_network_comes_back',
      () async {
        // Arrange
        final sync = SyncWiringTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheDeviceIsOffline()
            .givenTheAccountSaved(lines, record)
            .givenTheServerAnswers(serverRecord);

        // Act
        await sync.whenTheNetworkComesBack();

        // Assert
        sync
          ..thenTheRequestWentTo('/v1/me/progress/hexa-lines')
          ..thenTheSyncShows(
            const SyncFinished(SyncReport(sent: 1, confirmed: 1)),
          );
        await sync.thenTheAccountHas(
          lines,
          ProgressMother.record(
            score: 1500,
            at: DateTime.utc(2026, 11, 11, 10),
          ),
        );
      },
    );
  });

  group('RN-COM-87', () {
    test('should_ask_to_sign_in_and_keep_the_queue_when_the_session_expired_offline', () async {
      // Arrange
      final sync = SyncWiringTestApi()
          .givenTheSessionExpired()
          .givenTheDeviceIsOffline()
          .givenTheAccountSaved(lines, record);

      // Act
      await sync.whenTheNetworkComesBack();

      // Assert
      sync
        ..thenTheSyncShows(const SyncNeedsSignIn())
        ..thenNothingWentOut();
      await sync.thenTheQueueStillHas(lines);
    });

    test(
      'should_forget_the_session_and_keep_the_queue_when_the_server_rejects_it',
      () async {
        // Arrange
        final sync = SyncWiringTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheAccountSaved(lines, record)
            .givenTheServerRejectsTheSession();

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync
          ..thenTheSessionExpired()
          ..thenTheSessionIsForgotten();
        await sync.thenTheQueueStillHas(lines);
      },
    );
  });

  group('D-174', () {
    test('should_ask_to_sign_in_when_there_is_no_session', () async {
      // Arrange
      final sync = SyncWiringTestApi().givenTheAccountSaved(lines, record);

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync.thenItAsksToSignIn();
    });
  });
}
