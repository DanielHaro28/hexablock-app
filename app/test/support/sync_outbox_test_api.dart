import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/repositories/local_profile_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_progress_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_sync_outbox.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/drift_profile_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_progress_storage.dart';

/// The sync queue of the device, as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): what `DriftSyncOutbox` lists as pending and
/// what it keeps of an answer of the server (ARQ-04 §4, D-49).
///
/// A test only says what happens: `given…` leaves the device as the test
/// needs it and returns this API so the calls chain; a single `when…` reads
/// the queue or keeps an answer; and `then…` checks what the device keeps.
/// The progress is saved with `DriftProgressRepository`, as the app does,
/// so the marks and revisions are the real ones. The database lives in
/// memory (D-57) and is closed when the test ends.
///
/// Everything happens for the account of [ProfileMother.account], unless a
/// `given…` names the guest.
final class SyncOutboxTestApi {
  static final _account = ProfileMother.account();

  final _db = AppDatabase(
    NativeDatabase.memory(),
    clock: FakeClock(startDate: ProgressMother.now),
  );
  late final _progressStorage = DriftProgressStorage(_db);
  late final _progress = LocalProgressRepository(_progressStorage);
  late final _outbox = LocalSyncOutbox(_progressStorage);

  // What the `given…` do on the device, in order, before the `when…`;
  // the account signs in first, so its rows have their profile.
  late final _steps = <Future<void> Function()>[
    () => LocalProfileRepository(DriftProfileStorage(_db)).activate(_account),
  ];
  Future<void> Function()? _whileItIsSent;

  bool _acted = false;
  List<PendingProgress>? _pending;
  int? _confirmed;
  Object? _error;
  bool _errorExpected = false;

  /// The account saved [progress] in [game]: it is pending (D-49).
  SyncOutboxTestApi givenTheAccountSaved(
    GameKey game,
    VariantProgress progress,
  ) => _step(() => _progress.save(_account.id, game, progress));

  /// The guest saved [progress] in [game]: it never is pending (D-209).
  SyncOutboxTestApi givenTheGuestSaved(
    GameKey game,
    VariantProgress progress,
  ) => _step(() => _progress.save(ProfileId.guest, game, progress));

  /// The server already confirmed level [levelId] of the account.
  SyncOutboxTestApi givenTheServerConfirmed(String levelId) => _step(
    () =>
        (_db.update(_db.levelResults)
              ..where((row) => row.profileId.equals(_account.id.value))
              ..where((row) => row.levelId.equals(levelId)))
            .write(const LevelResultsCompanion(pending: Value(false))),
  );

  /// While the request travels, the account saves [progress] in [game].
  SyncOutboxTestApi givenTheAccountSavesWhileItIsSent(
    GameKey game,
    VariantProgress progress,
  ) {
    _before();
    _whileItIsSent = () => _progress.save(_account.id, game, progress);
    return this;
  }

  /// The database cannot be read, as a broken file would be.
  SyncOutboxTestApi givenTheDatabaseIsBroken() => _step(
    () => _db.customStatement('DROP TABLE ${_db.levelResults.actualTableName}'),
  );

  /// The queue of the account is read.
  Future<void> whenThePendingResultsAreRead() =>
      _when(() async => _pending = await _outbox.pending(_account.id));

  /// The queue of the guest is read: what a sync would send if the guest
  /// were the active profile.
  Future<void> whenThePendingResultsOfTheGuestAreRead() =>
      _when(() async => _pending = await _outbox.pending(ProfileId.guest));

  /// The queue of the account is read and sent twice before either answer
  /// is kept, as two syncs that overlap, and the server answers
  /// [consolidated] to both; the confirmed results are those of the second
  /// one.
  Future<void> whenTheSameAnswerIsKeptTwice(
    GameKey game,
    VariantProgress consolidated,
  ) => _when(() async {
    final sent = (await _outbox.pending(_account.id))
        .singleWhere((pending) => pending.game == game);
    await _outbox.markSent(_account.id, sent, consolidated);
    _confirmed = await _outbox.markSent(_account.id, sent, consolidated);
  });

  /// The queue of the account is read and sent, and the server answers
  /// [consolidated] for the results of [game].
  Future<void> whenTheServerAnswers(
    GameKey game,
    VariantProgress consolidated,
  ) => _when(() async {
    final sent = (await _outbox.pending(_account.id))
        .singleWhere((pending) => pending.game == game);
    await _whileItIsSent?.call();
    _confirmed = await _outbox.markSent(_account.id, sent, consolidated);
  });

  /// The account signed in and the device keeps [results] of [game], which
  /// the server has and the device did not (RN-COM-90).
  Future<void> whenTheServerResultsAreKept(
    GameKey game,
    VariantProgress results,
  ) => _when(
    () async =>
        _confirmed = await _outbox.keepConfirmed(_account.id, game, results),
  );

  /// The queue of the account is [pending], in this order.
  void thenThePendingResultsAre(List<PendingProgress> pending) {
    _expectNoError();
    expect(_pending, pending);
  }

  /// [count] results stopped being pending.
  void thenTheConfirmedResultsAre(int count) {
    _expectNoError();
    expect(_confirmed, count);
  }

  /// The device wrote [count] results of the server.
  void thenTheKeptResultsAre(int count) {
    _expectNoError();
    expect(_confirmed, count);
  }

  /// The account has [progress] in [game] on the device.
  Future<void> thenTheAccountHas(GameKey game, VariantProgress progress) async {
    _expectNoError();
    expect(await _progress.load(_account.id, game), progress);
  }

  /// [results] of the account in [game] are pending, and no other one.
  Future<void> thenStillPendingIn(GameKey game, Set<ResultKey> results) async {
    _expectNoError();
    final pending = await _outbox.pending(_account.id);
    expect({
      for (final entry in pending)
        if (entry.game == game) ...entry.revisions.keys,
    }, results);
  }

  /// The `when…` failed with a [PersistenceException] (D-39).
  void thenItFailsWithAPersistenceException() {
    _errorExpected = true;
    expect(_error, isA<PersistenceException>());
  }

  Future<void> _when(Future<void> Function() action) async {
    _before();
    _acted = true;
    addTearDown(_end);
    for (final step in _steps) {
      await step();
    }
    try {
      await action();
    } on AppException catch (error) {
      _error = error;
    }
  }

  SyncOutboxTestApi _step(Future<void> Function() step) {
    _before();
    _steps.add(step);
    return this;
  }

  Future<void> _end() async {
    await _db.close();
    if (_error != null && !_errorExpected) {
      fail('The when… failed and no then… expected it: $_error');
    }
  }

  void _expectNoError() {
    expect(_error, isNull, reason: 'the when… failed: $_error');
  }

  void _before() {
    if (_acted) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
  }
}
