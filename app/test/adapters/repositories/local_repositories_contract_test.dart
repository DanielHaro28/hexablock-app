import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/repository_contracts_test_api.dart';

/// Contract tests for all layer-3 local repositories against both in-memory
/// drivers and real Drift/platform drivers, plus real SQLite file reopening
/// (T-36).
void main() {
  const linesHex = GameKey('hexa-lines', 'hex');
  const linesSquare = GameKey('hexa-lines', 'square');
  const sortHex = GameKey('hexa-sort', 'hex');
  final account = ProfileMother.account(id: 'user-36', displayName: 'Ada');

  for (final backend in ContractBackend.values) {
    group('T-36 contract [${backend.name}]', () {
      test(
        'should_isolate_progress_by_profile_variant_and_topology_when_saved',
        () async {
          // Arrange
          final guestHex = ProgressMother.record(score: 100);
          final guestSquare = ProgressMother.record(score: 200);
          final accountHex = ProgressMother.record(score: 900);
          final api = await RepositoryContractsTestApi(backend)
              .givenAccountProfile(account);
          await api.givenSavedProgress(ProfileId.guest, linesHex, guestHex);
          await api.givenSavedProgress(
            ProfileId.guest,
            linesSquare,
            guestSquare,
          );
          await api.givenSavedProgress(account.id, linesHex, accountHex);

          // Act
          await api.whenProgressIsLoaded(ProfileId.guest, linesSquare);

          // Assert
          api.thenLoadedProgressIs(guestSquare);
        },
      );

      test(
        'should_confirm_pending_sync_and_clear_queue_when_server_answers',
        () async {
          // Arrange
          final api =
              await (await RepositoryContractsTestApi(backend)
                      .givenAccountProfile(account))
                  .givenSavedProgress(
                    account.id,
                    linesHex,
                    ProgressMother.record(score: 300),
                  );
          final consolidated = ProgressMother.record(score: 500);

          // Act
          await api.whenPendingSyncIsReadAndConfirmed(
            account.id,
            linesHex,
            consolidated,
          );

          // Assert
          api.thenPendingSyncIsEmptyAndConfirmed(1);
          api.thenLoadedProgressIs(consolidated);
        },
      );

      test(
        'should_retry_failed_saved_game_write_and_load_it_when_flushed',
        () async {
          // Arrange
          final api = RepositoryContractsTestApi(backend);
          const key = SavedGameKey(ProfileId.guest, linesHex);

          // Act
          await api.whenSavedGameRetriesAndFlushes(key, 'recovered-state');

          // Assert
          api.thenLoadedGameStateIs('recovered-state');
        },
      );

      test(
        'should_propagate_persistence_exception_when_storage_fails',
        () async {
          // Arrange
          final api = await RepositoryContractsTestApi(backend)
              .givenStorageFails();

          // Act
          await api.whenSavingProgress(
            ProfileId.guest,
            linesHex,
            ProgressMother.record(score: 100),
          );

          // Assert
          api.thenFailsWithPersistenceException();
        },
      );

      test(
        'should_store_and_read_downloaded_levels_with_any_topology_and_cursor',
        () async {
          // Arrange
          final api = RepositoryContractsTestApi(backend);
          final levels = [
            LevelMother.level(
              id: 'sort-any-101',
              order: 1,
              game: 'hexa-sort',
              shape: 'any',
            ),
            LevelMother.level(
              id: 'sort-hex-102',
              order: 2,
              game: 'hexa-sort',
              shape: 'hex',
            ),
          ];

          // Act
          await api.whenDownloadedLevelsAreStoredAndRead(
            sortHex,
            levels,
            'cursor-1',
          );

          // Assert
          api.thenDownloadedLevelsAre([
            'sort-any-101',
            'sort-hex-102',
          ], cursor: 'cursor-1');
        },
      );

      test('should_save_and_read_settings_and_theme_when_updated', () async {
        // Arrange
        final api = RepositoryContractsTestApi(backend);
        final settings = SettingsMother.withAudio(
          language: AppLanguage.es,
          musicOn: false,
        );

        // Act
        await api.whenSettingsAndThemeAreSavedAndRead(
          ProfileId.guest,
          settings,
          'theme-night',
        );

        // Assert
        api.thenSettingsAndThemeAre(settings, 'theme-night');
      });

      test('should_persist_spends_and_wallet_snapshot_when_recorded', () async {
        // Arrange
        final api = await RepositoryContractsTestApi(backend)
            .givenAccountProfile(account);
        final entry = SpendEntry(
          id: 'spend-1',
          kind: SpendKind.power,
          item: 'hammer',
          jars: 10,
          units: -1,
          createdAt: ProgressMother.now,
        );
        final snapshot = WalletSnapshot(
          earned: 100,
          spent: 10,
          inventory: const {'hammer': 2},
          updatedAt: ProgressMother.now,
        );

        // Act
        await api.whenSpendsAndWalletAreSavedAndRead(
          account.id,
          entry,
          snapshot,
        );

        // Assert
        api.thenSpendsAndWalletAre([entry], snapshot);
      });

      test('should_save_and_read_session_when_logged_in', () async {
        // Arrange
        final api = RepositoryContractsTestApi(backend);
        final session = SessionMother.of();

        // Act
        await api.whenSessionIsSavedAndRead(session);

        // Assert
        api.thenSessionIs(session);
      });
    });
  }

  group('T-36 real SQLite reopen', () {
    test(
      'should_preserve_all_persisted_state_when_reopening_real_sqlite_file',
      () async {
        // Arrange
        final api = await RepositoryContractsTestApi(ContractBackend.drift)
            .givenAccountProfile(account);
        final record = ProgressMother.record(score: 420);
        const savedKey = SavedGameKey(ProfileId.guest, linesHex);
        final entry = SpendEntry(
          id: 'spend-reopen',
          kind: SpendKind.purchase,
          item: 'theme-mint',
          jars: 25,
          units: 1,
          createdAt: ProgressMother.now,
        );
        final snapshot = WalletSnapshot(
          earned: 200,
          spent: 25,
          inventory: const {'theme-mint': 1},
          updatedAt: ProgressMother.now,
        );
        final levels = [
          LevelMother.level(
            id: 'sort-hex-201',
            order: 1,
            game: 'hexa-sort',
            shape: 'hex',
          ),
        ];

        await api.givenSavedProgress(account.id, linesHex, record);
        await api.givenSavedGameIsFlushed(savedKey, 'reopened-game');
        await api.givenDownloadedLevelsAreStored(
          sortHex,
          levels,
          'cursor-reopen',
        );
        await api.givenSpendAndWalletAreStored(account.id, entry, snapshot);

        // Act
        await api.whenDatabaseIsReopened(
          account.id,
          linesHex,
          savedKey,
          sortHex,
        );

        // Assert
        api.thenActiveProfileIs(account.id);
        api.thenLoadedProgressIs(record);
        api.thenLoadedGameStateIs('reopened-game');
        api.thenDownloadedLevelsAre(['sort-hex-201'], cursor: 'cursor-reopen');
        api.thenSpendsAndWalletAre([entry], snapshot);
      },
    );
  });
}
