import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/repositories/local_profile_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_spend_ledger_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_wallet_snapshot_repository.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/drift_profile_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_spend_ledger_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_wallet_snapshot_storage.dart';

/// The honey the device keeps, as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): the spend history of
/// `DriftSpendLedgerRepository` and the last wallet of
/// `DriftWalletSnapshotRepository` (ARQ-04 §2 and §4, D-263).
///
/// A test only says what happens: `given…` leaves the device as the test
/// needs it and returns this API so the calls chain; a single `when…` does
/// one thing with the history or the wallet; and `then…` reads what the
/// device keeps. The database lives in memory (D-57) and is closed when
/// the test ends. The account of [ProfileMother.account] is signed in.
final class WalletStorageTestApi {
  /// The account of the tests.
  static final ProfileId account = ProfileMother.account().id;

  /// The guest of the device.
  static const ProfileId guest = ProfileId.guest;

  final _db = AppDatabase(
    NativeDatabase.memory(),
    clock: FakeClock(startDate: ProgressMother.now),
  );
  late final _ledger = LocalSpendLedgerRepository(DriftSpendLedgerStorage(_db));
  late final _snapshots = LocalWalletSnapshotRepository(
    DriftWalletSnapshotStorage(_db),
  );

  late final _steps = <Future<void> Function()>[
    () =>
        LocalProfileRepository(DriftProfileStorage(_db))
            .activate(ProfileMother.account()),
  ];
  bool _acted = false;
  Object? _error;
  bool _errorExpected = false;

  /// [profile] spent [entries], in this order (RN-ECO-20).
  WalletStorageTestApi givenTheProfileSpent(
    ProfileId profile,
    List<SpendEntry> entries,
  ) => _step(() async {
    for (final entry in entries) {
      await _ledger.append(profile, entry);
    }
  });

  /// The server received the entries [ids] of the account (RN-ECO-30).
  WalletStorageTestApi givenTheServerReceived(Set<String> ids) =>
      _step(() => _ledger.markSent(account, ids));

  /// The server sent [snapshot] as the wallet of the account (RN-ECO-31).
  WalletStorageTestApi givenTheServerSentTheWallet(WalletSnapshot snapshot) =>
      _step(() => _snapshots.write(account, snapshot));

  /// The database cannot be read, as a broken file would be.
  WalletStorageTestApi givenTheDatabaseIsBroken() => _step(() async {
    await _db.customStatement('DROP TABLE ${_db.spendEntries.actualTableName}');
    await _db.customStatement(
      'DROP TABLE ${_db.walletSnapshots.actualTableName}',
    );
  });

  /// The history of the account has a row no entry could have written, of
  /// a [kind] the app does not know.
  WalletStorageTestApi givenACorruptEntry(String kind) => _step(
    () => _db.customStatement(
      'INSERT INTO ${_db.spendEntries.actualTableName} '
      '(profile_id, id, kind, item_id, jars, units, created_at, pending) '
      'VALUES (?, ?, ?, ?, 0, 0, 0, 1)',
      [account.value, 'bad', kind, 'item'],
    ),
  );

  /// [profile] spends [entry].
  Future<void> whenTheProfileSpends(ProfileId profile, SpendEntry entry) =>
      _when(() => _ledger.append(profile, entry));

  /// The server answers that it received the entries [ids] of the account.
  Future<void> whenTheServerReceives(Set<String> ids) =>
      _when(() => _ledger.markSent(account, ids));

  /// The server rejects the entries [ids] of the account (RN-ECO-33).
  Future<void> whenTheServerRejects(Set<String> ids) =>
      _when(() => _ledger.remove(account, ids));

  /// The history of the account on the server, [entries], is joined in at
  /// sign-in (RN-ECO-34).
  Future<void> whenTheServerHistoryIsJoined(List<SpendEntry> entries) =>
      _when(() => _ledger.merge(account, entries));

  /// The guest's history passes to the account (RN-ECO-35).
  Future<void> whenTheGuestHistoryIsImported() =>
      _when(() => _ledger.moveTo(guest, account));

  /// The history of [profile] is read.
  Future<void> whenTheHistoryIsRead(ProfileId profile) =>
      _when(() => _ledger.all(profile));

  /// The wallet of [profile] is read.
  Future<void> whenTheWalletIsRead(ProfileId profile) =>
      _when(() => _snapshots.read(profile));

  /// The server sends [snapshot] as the wallet of the account.
  Future<void> whenTheServerSendsTheWallet(WalletSnapshot snapshot) =>
      _when(() => _snapshots.write(account, snapshot));

  /// The history of [profile] is [ids], in this order.
  Future<void> thenTheHistoryIs(ProfileId profile, List<String> ids) async {
    _expectNoError();
    expect([for (final entry in await _ledger.all(profile)) entry.id], ids);
  }

  /// The history of [profile] keeps [entry] as it was written.
  Future<void> thenTheHistoryKeeps(ProfileId profile, SpendEntry entry) async {
    _expectNoError();
    expect(await _ledger.all(profile), contains(entry));
  }

  /// The entries of [profile] still to send are [ids].
  Future<void> thenThePendingEntriesAre(
    ProfileId profile,
    List<String> ids,
  ) async {
    _expectNoError();
    expect([for (final entry in await _ledger.pending(profile)) entry.id], ids);
  }

  /// The wallet the device keeps for [profile] is [snapshot], or none.
  Future<void> thenTheWalletIs(
    ProfileId profile,
    WalletSnapshot? snapshot,
  ) async {
    _expectNoError();
    expect(await _snapshots.read(profile), snapshot);
  }

  /// The device could not be read (D-39).
  void thenItFailsWithAPersistenceException() {
    _errorExpected = true;
    expect(_error, isA<PersistenceException>());
  }

  WalletStorageTestApi _step(Future<void> Function() step) {
    if (_acted) throw StateError('a given… after the when…');
    _steps.add(step);
    return this;
  }

  Future<void> _when(Future<void> Function() action) async {
    if (_acted) throw StateError('a second when…');
    _acted = true;
    addTearDown(_db.close);
    for (final step in _steps) {
      await step();
    }
    try {
      await action();
    } on AppException catch (error) {
      _error = error;
    }
  }

  void _expectNoError() {
    if (!_errorExpected) expect(_error, isNull);
  }
}
