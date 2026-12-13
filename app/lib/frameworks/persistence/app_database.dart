import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:hexa_application/hexa_application.dart';

import '../platform/system_clock.dart';
import 'app_database.steps.dart';
import 'web_database_guard.dart';

part 'app_database.g.dart';

/// Local player profiles (`guest` and signed-in accounts, ARQ-04 §2).
@DataClassName('ProfileRow')
class Profiles extends Table {
  /// `guest` or the account JWT subject.
  TextColumn get id => text()();

  /// `guest` or `account`.
  TextColumn get kind => text()();

  /// Public display name, `null` for the guest profile.
  TextColumn get displayName => text().nullable()();

  /// The `id` of the avatar of the shop chosen, `null` for none
  /// (RN-TND-21).
  TextColumn get avatarId => text().nullable()();

  /// Whether this profile is currently active on the device.
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();

  /// Creation timestamp in UTC milliseconds.
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Best attempt per completed level for level-based variants (ARQ-04 §2, D-49).
@DataClassName('LevelResultRow')
class LevelResults extends Table {
  /// Owner profile identifier.
  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.cascade)();

  /// Variant identifier from the contract.
  TextColumn get gameId => text()();

  /// Topology identifier.
  TextColumn get topology => text()();

  /// Level identifier (`D-47`).
  TextColumn get levelId => text()();

  /// Earned stars (1 to 3), if applicable.
  IntColumn get stars => integer().nullable()();

  /// Active completion time in milliseconds, if applicable.
  IntColumn get timeMs => integer().nullable()();

  /// Moves taken to complete the level.
  IntColumn get moves => integer()();

  /// Score reached in the level, if applicable.
  IntColumn get score => integer().nullable()();

  /// Timestamp in UTC milliseconds when this attempt was achieved.
  IntColumn get achievedAt => integer()();

  /// Moves in the best attempt without powers, if one exists.
  IntColumn get rankedMoves => integer().nullable()();

  /// Stars in the best attempt without powers, if applicable.
  IntColumn get rankedStars => integer().nullable()();

  /// Active time in the best attempt without powers, if applicable.
  IntColumn get rankedTimeMs => integer().nullable()();

  /// Score in the best attempt without powers, if applicable.
  IntColumn get rankedScore => integer().nullable()();

  /// UTC milliseconds when the best attempt without powers was achieved.
  IntColumn get rankedAchievedAt => integer().nullable()();

  /// Whether this result has pending changes to sync (D-49).
  BoolColumn get pending => boolean().withDefault(const Constant(true))();

  /// Monotonically incremented local revision counter (D-49).
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {profileId, gameId, topology, levelId};
}

/// High-score records for endless variants (ARQ-04 §2, D-49).
@DataClassName('RecordRow')
class Records extends Table {
  /// Owner profile identifier.
  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.cascade)();

  /// Variant identifier from the contract.
  TextColumn get gameId => text()();

  /// Topology identifier.
  TextColumn get topology => text()();

  /// Best score achieved.
  IntColumn get score => integer()();

  /// Timestamp in UTC milliseconds when the record was achieved.
  IntColumn get achievedAt => integer()();

  /// Best score without powers, if one exists.
  IntColumn get rankedScore => integer().nullable()();

  /// UTC milliseconds when the best score without powers was achieved.
  IntColumn get rankedAchievedAt => integer().nullable()();

  /// Whether this record has pending changes to sync (D-49).
  BoolColumn get pending => boolean().withDefault(const Constant(true))();

  /// Monotonically incremented local revision counter (D-49).
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {profileId, gameId, topology};
}

/// In-progress or paused games persisted across app restarts (ARQ-04 §2, D-37).
@DataClassName('SavedGameRow')
class SavedGames extends Table {
  /// Owner profile identifier.
  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.cascade)();

  /// Variant identifier from the contract.
  TextColumn get gameId => text()();

  /// Topology identifier.
  TextColumn get topology => text()();

  /// Serialized state, generator, undo history and active time (`D-37`).
  TextColumn get stateJson => text()();

  /// Codec version used to encode [stateJson].
  IntColumn get codecVersion => integer()();

  /// Timestamp in UTC milliseconds when the snapshot was written.
  IntColumn get savedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {profileId, gameId, topology};
}

/// Validated remote levels cached on the device (ARQ-04 §2, RN-COM-71, 76).
@DataClassName('DownloadedLevelRow')
class DownloadedLevels extends Table {
  /// Level identifier (`D-47`).
  TextColumn get id => text()();

  /// Variant identifier from the contract.
  TextColumn get gameId => text()();

  /// Topology identifier or `any`.
  TextColumn get topology => text()();

  /// Display order within the level list.
  IntColumn get order => integer()();

  /// Level definition version.
  IntColumn get version => integer()();

  /// Complete validated level JSON.
  TextColumn get json => text()();

  /// Timestamp in UTC milliseconds when the level was cached.
  IntColumn get downloadedAt => integer()();

  /// By game as well as by id (schema version 2, D-202): a level of one
  /// game never replaces the level of another, even if a server sent one
  /// with an id that is not of its game.
  @override
  Set<Column<Object>> get primaryKey => {gameId, id};
}

/// Incremental level download cursors per variant and topology (ARQ-04 §2, D-48).
@DataClassName('LevelSyncCursorRow')
class LevelSyncCursors extends Table {
  /// Variant identifier from the contract.
  TextColumn get gameId => text()();

  /// Topology identifier.
  TextColumn get topology => text()();

  /// `nextCursor` returned by the API.
  TextColumn get cursor => text()();

  @override
  Set<Column<Object>> get primaryKey => {gameId, topology};
}

/// The spend history of each profile, which is also its queue to the
/// server (ARQ-04 §2, RN-ECO-20, 30, D-263; schema version 3).
@DataClassName('SpendEntryRow')
class SpendEntries extends Table {
  /// Owner profile identifier.
  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.cascade)();

  /// Entry identifier, a UUID made on the phone, so sending it again
  /// changes nothing (RN-ECO-32).
  TextColumn get id => text()();

  /// `purchase` or `power`.
  TextColumn get kind => text()();

  /// The item bought or the power used.
  TextColumn get itemId => text()();

  /// Jars paid, 0 if the inventory paid.
  IntColumn get jars => integer()();

  /// Inventory units it adds (a purchase) or takes (a power).
  IntColumn get units => integer()();

  /// Timestamp in UTC milliseconds when the entry was written.
  IntColumn get createdAt => integer()();

  /// Whether the server has not received this entry yet (RN-ECO-30).
  BoolColumn get pending => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {profileId, id};
}

/// The last wallet the server sent for each account (ARQ-04 §2, RN-ECO-31;
/// schema version 3). The guest has no row (RN-ECO-35).
@DataClassName('WalletSnapshotRow')
class WalletSnapshots extends Table {
  @override
  String get tableName => 'wallet_snapshot';

  /// Owner profile identifier.
  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.cascade)();

  /// Honey earned, as the server computed it.
  IntColumn get earned => integer()();

  /// Jars spent, as the server counted them.
  IntColumn get spent => integer()();

  /// The inventory, as JSON `{itemId: units}`.
  TextColumn get inventoryJson => text()();

  /// Timestamp in UTC milliseconds when the server sent it.
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {profileId};
}

/// Local SQLite database backed by Drift (ARQ-04, ADR-001 §2.1).
@DriftDatabase(
  tables: [
    Profiles,
    LevelResults,
    Records,
    SavedGames,
    DownloadedLevels,
    LevelSyncCursors,
    SpendEntries,
    WalletSnapshots,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Creates the database over a custom [QueryExecutor] (such as an in-memory
  /// database in tests, D-57).
  AppDatabase(super.e, {IClock? clock}) : _clock = clock ?? SystemClock();

  /// Opens the default persistent SQLite database on the device.
  AppDatabase.open({IClock? clock})
    : _clock = clock ?? SystemClock(),
      super(driftDatabase(name: 'hexablock', web: webDatabaseOptions()));

  final IClock _clock;

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await into(profiles).insert(
        ProfilesCompanion.insert(
          id: ProfileId.guest.value,
          kind: ProfileKind.guest.name,
          isActive: const Value(true),
          createdAt: _clock.now().toUtc().millisecondsSinceEpoch,
        ),
      );
    },
    // One step per schema version, each over the tables as that version
    // left them (`app_database.steps.dart`, from `drift_schemas/`), so an
    // update never loses the progress (ARQ-04 §6).
    onUpgrade: stepByStep(
      // The downloaded levels are kept by game and id (D-202). Drift
      // rebuilds the table and copies its rows: their ids were unique.
      from1To2: (m, schema) =>
          m.alterTable(TableMigration(schema.downloadedLevels)),
      // The honey of each profile (D-263): two new tables, empty.
      from2To3: (m, schema) async {
        await m.createTable(schema.spendEntries);
        await m.createTable(schema.walletSnapshot);
      },
      from3To4: (m, schema) => transaction(() async {
        await m.addColumn(schema.records, schema.records.rankedScore);
        await m.addColumn(schema.records, schema.records.rankedAchievedAt);
        await m.addColumn(schema.levelResults, schema.levelResults.rankedMoves);
        await m.addColumn(schema.levelResults, schema.levelResults.rankedStars);
        await m.addColumn(
          schema.levelResults,
          schema.levelResults.rankedTimeMs,
        );
        await m.addColumn(schema.levelResults, schema.levelResults.rankedScore);
        await m.addColumn(
          schema.levelResults,
          schema.levelResults.rankedAchievedAt,
        );
        // Existing results were all played without powers (RN-COM-116).
        await customStatement('''
          UPDATE records SET ranked_score = score, ranked_achieved_at = achieved_at
        ''');
        await customStatement('''
          UPDATE level_results SET ranked_moves = moves, ranked_stars = stars,
            ranked_time_ms = time_ms, ranked_score = score,
            ranked_achieved_at = achieved_at
        ''');
        // Commit the version with the new columns so an interrupted open
        // cannot try to add them again.
        await customStatement('PRAGMA user_version = 4');
      }),
      // The avatar of each profile (RN-TND-21): a new column, empty.
      from4To5: (m, schema) => transaction(() async {
        await m.addColumn(schema.profiles, schema.profiles.avatarId);
        await customStatement('PRAGMA user_version = 5');
      }),
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
