import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/repositories/local_level_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_profile_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_progress_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_spend_ledger_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_wallet_snapshot_repository.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/asset_level_source.dart';
import 'package:hexablock_app/frameworks/persistence/drift_downloaded_level_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_profile_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_progress_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_spend_ledger_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_wallet_snapshot_storage.dart';

import '../generated_migrations/schema.dart';
import '../generated_migrations/schema_v1.dart' as v1;
import '../generated_migrations/schema_v3.dart' as v3;
import '../generated_migrations/schema_v4.dart' as v4;
import 'level_mapper_mother.dart';

/// An update of the app over the database of an older version, as a test
/// sees it (D-176, ESTRATEGIA-PRUEBAS §5.1, ARQ-04 §6): the update never
/// loses what the device kept.
///
/// A test only says what happens: `given…` leaves a database of schema
/// version 1, from its dump in `drift_schemas/`, with what the test needs;
/// a single `when…` opens the current app over it; and `then…` checks the
/// schema it left and reads what it kept through the repositories of the
/// app. Drift's [SchemaVerifier] builds the old database in memory (D-57).
final class DatabaseMigrationTestApi {
  final _verifier = SchemaVerifier(GeneratedHelper());
  final _clock = FakeClock(startDate: DateTime.utc(2026, 12, 3));

  // What the `given…` write in the version 1 database, in order.
  final _steps = <Future<void> Function(v1.DatabaseAtV1)>[];
  Future<void> Function(v3.DatabaseAtV3)? _seedV3;
  Future<void> Function(v4.DatabaseAtV4)? _seedV4;

  // The schema version of the old database: 1 unless a `given…` says.
  int _from = 1;

  bool _acted = false;
  AppDatabase? _db;
  Object? _mismatch;

  /// The version 1 database keeps the guest with a [score] record in
  /// [gameId] on [topologyId] (RN-COM-80).
  DatabaseMigrationTestApi givenTheGuestHasARecord(
    String gameId,
    String topologyId,
    int score,
  ) => _step((db) async {
    await db
        .into(db.profiles)
        .insert(
          v1.ProfilesCompanion.insert(
            id: ProfileId.guest.value,
            kind: ProfileKind.guest.name,
            isActive: const Value(1), // a boolean, as SQLite keeps it
            createdAt: 0,
          ),
        );
    await db
        .into(db.records)
        .insert(
          v1.RecordsCompanion.insert(
            profileId: ProfileId.guest.value,
            gameId: gameId,
            topology: topologyId,
            score: score,
            achievedAt: 0,
          ),
        );
  });

  /// The version 1 database keeps [level], downloaded for [topologyId],
  /// and [cursor].
  DatabaseMigrationTestApi givenADownloadKept(
    String topologyId,
    LevelDefinition level, {
    required String cursor,
  }) => _step((db) async {
    await db
        .into(db.downloadedLevels)
        .insert(
          v1.DownloadedLevelsCompanion.insert(
            id: level.id,
            gameId: level.gameId,
            topology: level.topology,
            order: level.order,
            version: level.version,
            json: _encode(level),
            downloadedAt: 0,
          ),
        );
    await db
        .into(db.levelSyncCursors)
        .insert(
          v1.LevelSyncCursorsCompanion.insert(
            gameId: level.gameId,
            topology: topologyId,
            cursor: cursor,
          ),
        );
  });

  /// The old database is of schema version 2, empty, as the app left it
  /// before the honey (D-263).
  DatabaseMigrationTestApi givenADatabaseOfVersion2() {
    if (_steps.isNotEmpty) throw StateError('the given… write version 1');
    _from = 2;
    return this;
  }

  /// Version 3 already holds a record and a completed level.
  DatabaseMigrationTestApi givenVersion3HasProgress() {
    _from = 3;
    _seedV3 = (db) async {
      final at = ProgressMother.earlier.millisecondsSinceEpoch;
      await db
          .into(db.profiles)
          .insert(
            v3.ProfilesCompanion.insert(
              id: ProfileId.guest.value,
              kind: ProfileKind.guest.name,
              isActive: const Value(1),
              createdAt: at,
            ),
          );
      await db
          .into(db.records)
          .insert(
            v3.RecordsCompanion.insert(
              profileId: ProfileId.guest.value,
              gameId: 'hexa-lines',
              topology: 'hex',
              score: 7500,
              achievedAt: at,
              pending: const Value(0),
              revision: const Value(4),
            ),
          );
      await db
          .into(db.levelResults)
          .insert(
            v3.LevelResultsCompanion.insert(
              profileId: ProfileId.guest.value,
              gameId: 'hexa-fit',
              topology: 'hex',
              levelId: 'fit-hex-001',
              moves: 3,
              stars: const Value(2),
              timeMs: const Value(5000),
              achievedAt: at,
              pending: const Value(0),
              revision: const Value(5),
            ),
          );
    };
    return this;
  }

  /// Version 4 holds the guest, before profiles had an avatar.
  DatabaseMigrationTestApi givenVersion4HasTheGuest() {
    _from = 4;
    _seedV4 = (db) => db
        .into(db.profiles)
        .insert(
          v4.ProfilesCompanion.insert(
            id: ProfileId.guest.value,
            kind: ProfileKind.guest.name,
            isActive: const Value(1),
            createdAt: 0,
          ),
        );
    return this;
  }

  /// The app, updated, opens the database and migrates it to the current
  /// version.
  Future<void> whenTheAppIsUpdated() async {
    if (_acted) throw StateError('a test has a single when…');
    _acted = true;
    final schema = await _verifier.schemaAt(_from);
    if (_from == 1) {
      final old = v1.DatabaseAtV1(schema.newConnection());
      for (final step in _steps) {
        await step(old);
      }
      await old.close();
    }
    if (_seedV3 case final seed?) {
      final old = v3.DatabaseAtV3(schema.newConnection());
      await seed(old);
      await old.close();
    }
    if (_seedV4 case final seed?) {
      final old = v4.DatabaseAtV4(schema.newConnection());
      await seed(old);
      await old.close();
    }
    final db = _db = AppDatabase(schema.newConnection(), clock: _clock);
    addTearDown(db.close);
    try {
      await _verifier.migrateAndValidate(db, db.schemaVersion);
    } on SchemaMismatch catch (error) {
      _mismatch = error;
    }
  }

  /// The database has the schema of the current version, as its dump in
  /// `drift_schemas/` says.
  void thenTheSchemaIsTheCurrentOne() {
    expect(_mismatch, isNull, reason: '$_mismatch');
    expect(_theDb.schemaVersion, GeneratedHelper.versions.last);
  }

  /// The guest still has its [score] record in [gameId] on [topologyId].
  Future<void> thenTheGuestKeepsTheRecord(
    String gameId,
    String topologyId,
    int score,
  ) async {
    final progress = await LocalProgressRepository(
      DriftProgressStorage(_theDb),
    ).load(ProfileId.guest, GameKey(gameId, topologyId));
    expect(
      progress,
      isA<HighScoreProgress>().having((p) => p.score, 'score', score),
    );
  }

  /// Version 4 keeps both results eligible for ranking and their revisions.
  Future<void> thenTheExistingProgressIsRanked() async {
    final repository = LocalProgressRepository(DriftProgressStorage(_theDb));
    expect(
      await repository.load(
        ProfileId.guest,
        const GameKey('hexa-lines', 'hex'),
      ),
      ProgressMother.record(score: 7500),
    );
    expect(
      await repository.load(ProfileId.guest, const GameKey('hexa-fit', 'hex')),
      ProgressMother.levels({
        'fit-hex-001': ProgressMother.attempt(stars: 2, timeMs: 5000),
      }),
    );
    final record = await _theDb.select(_theDb.records).getSingle();
    final level = await _theDb.select(_theDb.levelResults).getSingle();
    expect((record.pending, record.revision), (false, 4));
    expect((level.pending, level.revision), (false, 5));
  }

  /// The device still keeps the levels [ids] of [gameId] on [topologyId]
  /// and [cursor].
  Future<void> thenTheDeviceKeeps(
    String gameId,
    String topologyId,
    List<String> ids, {
    required String cursor,
  }) async {
    final levels = LocalLevelRepository(
      DriftDownloadedLevelStorage(_theDb),
      AssetLevelSource(rootBundle),
      _clock,
      LevelMapperMother.ofTheApp(),
    );
    final game = GameKey(gameId, topologyId);
    expect([for (final level in await levels.downloaded(game)) level.id], ids);
    expect(await levels.cursor(game), cursor);
  }

  /// The guest has no spend history and no wallet of the server: the
  /// honey starts from its progress (D-263, RN-ECO-35).
  Future<void> thenTheGuestHasNoSpendsYet() async {
    expect(
      await LocalSpendLedgerRepository(
        DriftSpendLedgerStorage(_theDb),
      ).all(ProfileId.guest),
      isEmpty,
    );
    expect(
      await LocalWalletSnapshotRepository(
        DriftWalletSnapshotStorage(_theDb),
      ).read(ProfileId.guest),
      isNull,
    );
  }

  /// The guest is still there, with no avatar (RN-TND-21).
  Future<void> thenTheGuestHasNoAvatar() async {
    final guest = await LocalProfileRepository(
      DriftProfileStorage(_theDb),
    ).guest();
    expect((guest.id, guest.avatarId), (ProfileId.guest, null));
  }

  DatabaseMigrationTestApi _step(Future<void> Function(v1.DatabaseAtV1) step) {
    if (_acted) throw StateError('a given… after the when…');
    _steps.add(step);
    return this;
  }

  static String _encode(LevelDefinition level) =>
      jsonEncode(LevelMapperMother.ofTheApp().toJson(level));

  AppDatabase get _theDb => _db ?? fail('No when… opened the database');
}
