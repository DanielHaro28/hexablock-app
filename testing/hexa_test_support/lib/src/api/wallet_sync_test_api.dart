import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_economy_files.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_gateway.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_sync_outbox.dart';
import '../application/fake_unit_of_work.dart';
import '../application/fake_wallet_gateway.dart';
import '../application/fake_wallet_snapshot_repository.dart';
import '../application/in_memory_session_store.dart';
import '../engine/fake_clock.dart';
import '../mothers/economy_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/progress_mother.dart';
import '../mothers/session_mother.dart';
import '../mothers/shop_mother.dart';

/// Syncing the honey of an account, as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): the spend entries that `SyncProgressUseCase`
/// sends, the wallet that `PullProgressUseCase` downloads at sign-in and
/// the balance the player sees after signing out (RN-ECO-30 to 36).
///
/// A test only says what happens: `given…` sets what this phone and the
/// server keep and returns this API so the calls chain; `when…` syncs,
/// signs in or signs out; `then…` checks what reached the server, the
/// spend history of the device, the wallet it keeps for the account and
/// the wallet the player sees (what `GetWalletUseCase` reads). This class
/// builds the use cases over the device and the API in memory (D-56). The
/// economy is the one of [EconomyMother], whose starting gift is 50, and
/// the catalog the one of [ShopMother]. The account of
/// [ProfileMother.account] is the active profile, with no progress: its
/// earned honey is what the server says (RN-ECO-31).
final class WalletSyncTestApi {
  static final _account = ProfileMother.account();

  /// Another account that signed in on the same device before.
  static const _otherAccount = ProfileId('user-2');

  final _server = FakeWalletGateway();
  final _spends = FakeSpendLedgerRepository();
  final _snapshots = FakeWalletSnapshotRepository();
  final _profiles = FakeProfileRepository(
    guestCreatedAt: ProfileMother.createdAt,
    active: _account,
  );
  final _clock = FakeClock(startDate: ProgressMother.now);
  bool _switchWhileSending = false;

  Object? _error;

  /// The server computed [earned] jars for the account (RN-ECO-31).
  WalletSyncTestApi givenTheServerComputes(int earned) {
    _server.earned = earned;
    return this;
  }

  /// This phone spent [entries] with the account: they wait in the queue
  /// (RN-ECO-30).
  WalletSyncTestApi givenThisPhoneSpent(List<SpendEntry> entries) {
    _spends.keep(_account.id, entries);
    return this;
  }

  /// This phone spent [entries] as the guest (RN-ECO-35).
  WalletSyncTestApi givenTheGuestSpent(List<SpendEntry> entries) {
    _spends.keep(ProfileId.guest, entries);
    return this;
  }

  /// The server already keeps [entries]: another phone of the account
  /// sent them, or this one did and its answer was lost.
  WalletSyncTestApi givenTheServerKeeps(List<SpendEntry> entries) {
    _server.keep(entries);
    return this;
  }

  /// The server rejects the entry [id] because of [reason] (RN-ECO-33).
  WalletSyncTestApi givenTheServerRejects(String id, String reason) {
    _server.rejects[id] = reason;
    return this;
  }

  /// The API cannot be reached: the gateway throws [failure].
  WalletSyncTestApi givenTheApiFails(AppException failure) {
    _server.failure = failure;
    return this;
  }

  /// While the first batch travels, the account signs out and another one
  /// signs in (D-237).
  WalletSyncTestApi givenAnotherAccountSignsInWhileItIsSent() {
    _switchWhileSending = true;
    return this;
  }

  /// While the wallet is downloaded, the account signs out and another one
  /// signs in.
  WalletSyncTestApi givenAnotherAccountSignsInWhileItIsDownloaded() {
    _server.whileFetching = _switchAccount;
    return this;
  }

  /// The progress and then the spend entries of the account are synced.
  Future<void> whenTheWalletIsSynced() async {
    if (_switchWhileSending) _server.whilePushing = _switchAccount;
    final sync = SyncProgressUseCase(
      FakeProgressGateway(),
      FakeSyncOutbox(),
      _profiles,
      _server,
      _spends,
      _snapshots,
      _clock,
      FakeUnitOfWork(),
    );
    await _run(() => sync.execute(()));
  }

  /// The account signed in and its progress and wallet are downloaded
  /// (RN-ECO-34).
  Future<void> whenTheAccountSignsIn() async {
    final outbox = FakeSyncOutbox();
    final pull = PullProgressUseCase(
      FakeProgressGateway(),
      outbox.repository,
      outbox,
      const _NoLevels(),
      _profiles,
      FakeUnitOfWork(),
      _server,
      _spends,
      _snapshots,
      _clock,
    );
    await _run(() => pull.execute(()));
  }

  /// The account signs out (RN-ECO-36).
  Future<void> whenTheAccountSignsOut() async {
    final logout = LogoutUseCase(
      InMemorySessionStore(SessionMother.of()),
      _profiles,
    );
    await _run(() => logout.execute(()));
  }

  /// The server got [batches] of entries, in this order, and nothing
  /// else: only spends, never earned honey (RN-ECO-31).
  void thenTheServerReceived(List<List<SpendEntry>> batches) {
    expect(_error, isNull, reason: 'the use case threw $_error');
    expect(_server.received, batches);
  }

  /// Nothing reached the server.
  void thenNothingReachedTheServer() {
    expect(_server.received, isEmpty);
  }

  /// The server keeps [entries], each once (RN-ECO-30).
  void thenTheServerKeeps(List<SpendEntry> entries) {
    expect(_server.kept, entries);
  }

  /// The account's history on the device is [entries], in this order
  /// (RN-ECO-32, 33).
  Future<void> thenTheHistoryIs(List<SpendEntry> entries) async {
    expect(await _spends.all(_account.id), entries);
  }

  /// [entries] of the account are still pending, and no other one.
  Future<void> thenStillPending(List<SpendEntry> entries) async {
    expect(await _spends.pending(_account.id), entries);
  }

  /// The device keeps the server's wallet for the account: [earned] and
  /// [spent] jars and [inventory], received now (RN-ECO-31).
  Future<void> thenTheAccountWalletIs({
    required int earned,
    required int spent,
    Map<String, int> inventory = const {},
  }) async {
    expect(
      await _snapshots.read(_account.id),
      WalletSnapshot(
        earned: earned,
        spent: spent,
        inventory: inventory,
        updatedAt: _clock.now(),
      ),
    );
  }

  /// The device keeps no wallet of the server for the account.
  Future<void> thenNoAccountWalletIsKept() async {
    expect(await _snapshots.read(_account.id), isNull);
  }

  /// The player sees a balance of [balance] jars (RN-ECO-21, 40).
  Future<void> thenTheBalanceIs(int balance) async {
    expect((await _wallet()).balance, balance);
  }

  /// The player has [units] of [key] (RN-ECO-21): what was bought is kept
  /// (RN-ECO-32).
  Future<void> thenTheUnitsOf(String key, int units) async {
    expect((await _wallet()).units(key), units);
  }

  /// No honey can be spent, not even 1 jar, until the balance is ≥ 0
  /// again (RN-ECO-22, 32).
  Future<void> thenNoHoneyCanBeSpent() async {
    expect((await _wallet()).canPay(1), isFalse);
  }

  /// What the gateway threw came out of the use case, for the exception
  /// aspect to turn into a failure (D-161).
  void thenTheFailureComesThrough(AppException failure) {
    expect(_error, same(failure));
  }

  /// The wallet of the active profile, as `GetWalletUseCase` reads it.
  Future<Wallet> _wallet() async {
    expect(_error, isNull, reason: 'the use case threw $_error');
    return GetWalletUseCase(
      _profiles,
      FakeProgressRepository(),
      FakeLevelRepository(),
      _spends,
      _snapshots,
      FakeEconomyConfig(EconomyMother.config()),
      FakeShopCatalog(ShopMother.catalog()),
    ).execute(()).right;
  }

  Future<void> _switchAccount() async =>
      _profiles.keep(ProfileMother.account(id: _otherAccount.value));

  Future<void> _run(Future<Object?> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      _error = error;
    }
  }
}

/// No game is played by levels: the account has no progress here.
final class _NoLevels implements IProgressModels {
  const _NoLevels();

  @override
  IProgressModel<LevelAttempt>? of(String gameId) => null;
}
