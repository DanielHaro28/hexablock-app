import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/presentation/sync/sync_cubit.dart';

import '../../support/sync_cubit_test_api.dart';

/// The sync of the progress when the network comes back (API-08).
void main() {
  const report = SyncReport(sent: 2, confirmed: 2);

  group('RN-COM-86', () {
    test('should_send_the_queue_when_the_network_comes_back', () async {
      // Arrange
      final sync = SyncCubitTestApi()
          .givenTheDeviceIsOffline()
          .givenTheSyncReports(report);

      // Act
      await sync.whenTheNetworkComesBack();

      // Assert
      sync
        ..thenTheSyncRan(1)
        ..thenTheStateIs(const SyncFinished(report));
    });

    test('should_let_the_player_go_on_when_the_sync_is_slow', () async {
      // Arrange
      final sync = SyncCubitTestApi()
          .givenTheDeviceIsOffline()
          .givenTheSyncIsSlow();

      // Act
      await sync.whenTheNetworkComesBack();

      // Assert
      sync.thenTheStateIs(const SyncRunning());
    });

    test('should_sync_once_more_when_asked_while_a_sync_runs', () async {
      // Arrange
      final sync = SyncCubitTestApi()
          .givenTheDeviceIsOffline()
          .givenTheSyncReports(report);

      // Act
      await sync.whenASyncIsAskedTwiceWhileTheFirstRuns();

      // Assert
      sync
        ..thenTheSyncRan(2)
        ..thenTheStateIs(const SyncFinished(report));
    });

    test('should_sync_again_when_asked_after_the_app_opened', () async {
      // Arrange
      final sync = SyncCubitTestApi().givenTheSyncReports(report);

      // Act
      await sync.whenASyncIsAskedAfterTheAppOpened();

      // Assert
      sync
        ..thenTheSyncRan(2)
        ..thenTheStateIs(const SyncFinished(report));
    });

    test('should_not_sync_again_when_the_network_goes_away', () async {
      // Arrange
      final sync = SyncCubitTestApi();

      // Act
      await sync.whenTheNetworkGoesAway();

      // Assert: only the sync of the app that opened with a network
      sync.thenTheSyncRan(1);
    });

    test('should_tell_nothing_when_there_was_nothing_to_send', () async {
      // Arrange
      final sync = SyncCubitTestApi()
          .givenTheDeviceIsOffline()
          .givenTheSyncReports(SyncReport.nothingToSend);

      // Act
      await sync.whenTheNetworkComesBack();

      // Assert
      sync.thenTheStateIs(const SyncIdle());
    });

    test(
      'should_not_sync_when_the_network_comes_back_after_it_closes',
      () async {
        // Arrange
        final sync = SyncCubitTestApi().givenTheDeviceIsOffline();

        // Act
        await sync.whenTheNetworkComesBackAfterItCloses();

        // Assert
        sync.thenTheSyncRan(0);
      },
    );
  });

  group('D-223', () {
    test('should_send_the_queue_when_the_app_opens_with_a_network', () async {
      // Arrange
      final sync = SyncCubitTestApi().givenTheSyncReports(report);

      // Act
      await sync.whenTheAppOpens();

      // Assert: once, though the network repeats its state when heard
      sync
        ..thenTheSyncRan(1)
        ..thenTheStateIs(const SyncFinished(report));
    });

    test('should_send_nothing_when_the_app_opens_without_a_network', () async {
      // Arrange
      final sync = SyncCubitTestApi().givenTheDeviceIsOffline();

      // Act
      await sync.whenTheAppOpens();

      // Assert
      sync
        ..thenTheSyncRan(0)
        ..thenTheStateIs(const SyncIdle());
    });
  });

  group('RN-COM-85', () {
    test('should_keep_the_queue_when_asked_without_a_network', () async {
      // Arrange
      final sync = SyncCubitTestApi().givenTheDeviceIsOffline();

      // Act
      await sync.whenASyncIsAsked();

      // Assert
      sync
        ..thenTheSyncRan(0)
        ..thenTheStateIs(const SyncIdle());
    });
  });

  group('RN-COM-87', () {
    test(
      'should_ask_to_sign_in_when_the_session_expired_while_offline',
      () async {
        // Arrange
        final sync = SyncCubitTestApi()
            .givenTheDeviceIsOffline()
            .givenTheSessionExpired();

        // Act
        await sync.whenTheNetworkComesBack();

        // Assert
        sync.thenTheStateIs(const SyncNeedsSignIn());
      },
    );
  });

  group('D-174', () {
    test('should_tell_nothing_when_there_is_no_account', () async {
      // Arrange
      final sync = SyncCubitTestApi()
          .givenTheDeviceIsOffline()
          .givenThereIsNoAccount();

      // Act
      await sync.whenTheNetworkComesBack();

      // Assert
      sync.thenTheStateIs(const SyncIdle());
    });
  });

  group('D-204', () {
    test('should_show_the_failure_when_the_sync_fails', () async {
      // Arrange
      final sync = SyncCubitTestApi()
          .givenTheDeviceIsOffline()
          .givenTheSyncFails(const NetworkFailure(timeout: true));

      // Act
      await sync.whenTheNetworkComesBack();

      // Assert
      sync.thenTheStateIs(const SyncFailed(NetworkFailure(timeout: true)));
    });
  });

  group('D-224', () {
    test('should_download_the_progress_when_the_account_signs_in_with_a'
        '_network', () async {
      // Arrange
      final sync = SyncCubitTestApi();

      // Act
      await sync.whenTheAccountSignsIn();

      // Assert
      sync.thenTheDownloadRan(1);
    });

    test(
      'should_send_the_queue_after_the_download_when_the_account_signs_in',
      () async {
        // Arrange
        final sync = SyncCubitTestApi().givenTheSyncReports(
          const SyncReport(sent: 1, confirmed: 1),
        );

        // Act
        await sync.whenTheAccountSignsIn();

        // Assert
        sync
          ..thenTheSyncRan(2)
          ..thenTheStateIs(
            const SyncFinished(SyncReport(sent: 1, confirmed: 1)),
          );
      },
    );

    test(
      'should_download_nothing_when_the_account_signs_in_without_a_network',
      () async {
        // Arrange
        final sync = SyncCubitTestApi().givenTheDeviceIsOffline();

        // Act
        await sync.whenTheAccountSignsIn();

        // Assert
        sync.thenTheDownloadRan(0);
      },
    );

    test('should_download_when_the_network_comes_back_after_a_sign_in_without'
        '_one', () async {
      // Arrange
      final sync = SyncCubitTestApi().givenTheDeviceIsOffline();

      // Act
      await sync.whenTheNetworkComesBackAfterASignIn();

      // Assert
      sync.thenTheDownloadRan(1);
    });

    test('should_download_again_when_the_network_comes_back_after_a_download'
        '_that_failed', () async {
      // Arrange
      final sync = SyncCubitTestApi().givenTheFirstDownloadFails(
        const NetworkFailure(timeout: false),
      );

      // Act
      await sync.whenTheNetworkComesBackAfterASignIn();

      // Assert
      sync.thenTheDownloadRan(2);
    });

    test('should_not_download_again_when_the_network_comes_back_after_a'
        '_download_that_worked', () async {
      // Arrange
      final sync = SyncCubitTestApi();

      // Act
      await sync.whenTheNetworkComesBackAfterASignIn();

      // Assert
      sync.thenTheDownloadRan(1);
    });

    test(
      'should_not_download_again_when_the_first_download_had_no_session',
      () async {
        // Arrange
        final sync = SyncCubitTestApi().givenTheFirstDownloadFails(
          const SessionFailure(expired: false),
        );

        // Act
        await sync.whenTheNetworkComesBackAfterASignIn();

        // Assert
        sync.thenTheDownloadRan(1);
      },
    );

    test('should_download_once_when_the_network_comes_back_while_the_account'
        '_signs_in', () async {
      // Arrange
      final sync = SyncCubitTestApi();

      // Act
      await sync.whenTheNetworkComesBackWhileTheAccountSignsIn();

      // Assert
      sync.thenTheDownloadRan(1);
    });

    test('should_download_for_the_new_account_after_the_running_download_when'
        '_another_account_signs_in', () async {
      // Arrange
      final sync = SyncCubitTestApi();

      // Act
      await sync.whenAnotherAccountSignsInWhileTheDownloadRuns();

      // Assert
      sync
        ..thenTheDownloadRan(2)
        ..thenTheDownloadsNeverOverlapped();
    });

    test('should_not_download_again_when_the_network_comes_back_after_the'
        '_download_of_the_new_account_worked', () async {
      // Arrange
      final sync = SyncCubitTestApi().givenTheFirstDownloadFails(
        const NetworkFailure(timeout: false),
      );

      // Act
      await sync.whenTheNetworkComesBackAfterAnotherAccountSignedIn();

      // Assert
      sync.thenTheDownloadRan(2);
    });

    test('should_download_again_when_the_network_came_back_while_a_download'
        '_that_failed_ran', () async {
      // Arrange
      final sync = SyncCubitTestApi().givenTheFirstDownloadFails(
        const NetworkFailure(timeout: false),
      );

      // Act
      await sync.whenTheNetworkComesBackWhileTheDownloadRuns();

      // Assert
      sync.thenTheDownloadRan(2);
    });
  });

  group('RN-COM-87', () {
    test(
      'should_keep_needs_sign_in_when_subsequent_sync_sees_no_session',
      () async {
        // Arrange
        final sync = SyncCubitTestApi();

        // Act
        await sync.whenASyncRunsAfterSessionExpired();

        // Assert
        sync.thenTheStateIs(const SyncNeedsSignIn());
      },
    );
  });
}
