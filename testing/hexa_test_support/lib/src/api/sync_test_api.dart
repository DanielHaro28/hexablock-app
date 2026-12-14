import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/fake_profile_repository.dart';
import '../application/fake_progress_gateway.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_sync_outbox.dart';
import '../application/fake_unit_of_work.dart';
import '../application/fake_wallet_gateway.dart';
import '../application/fake_wallet_snapshot_repository.dart';
import '../engine/fake_clock.dart';
import '../mothers/profile_mother.dart';
import '../mothers/progress_mother.dart';

/// Syncing the progress, as a test sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1).
///
/// A test only says what happens: `given…` sets what the device and the
/// server have and returns this API so the calls chain; `when…` syncs;
/// `then…` checks what reached the API, what the device ends up with and
/// what is still pending. This class builds the use cases over the outbox
/// and the API in memory (D-56).
///
/// It also downloads the progress at sign-in (RN-COM-90): every game is
/// played by levels with [ProgressMother.fewestMoves] as its rule of the
/// best attempt, unless a `given…` says otherwise (D-213).
///
/// The account of [ProfileMother.account] is the active profile: the
/// `SessionAspect` lets the sync run only with a session (D-174). It has
/// no honey to sync: that is `WalletSyncTestApi`.
final class SyncTestApi {
  static final _account = ProfileMother.account();

  /// Another account that signed in on the same device before.
  static const _otherAccount = ProfileId('user-2');

  final _outbox = FakeSyncOutbox();
  final _api = FakeProgressGateway();
  Profile _active = _account;

  final _rules = <String, IProgressModel<LevelAttempt>?>{};
  IProgressModel<LevelAttempt> _rule = ProgressMother.fewestMoves;
  bool _switchWhilePulling = false;
  bool _switchWhilePushing = false;

  Either<AppFailure, SyncReport>? _result;
  Either<AppFailure, int>? _pulled;
  Object? _error;

  /// The account has [progress] in [game] on the device, saved after the
  /// last sync: pending, unless [pending] says it was already confirmed.
  SyncTestApi givenTheDeviceHas(
    GameKey game,
    VariantProgress progress, {
    bool pending = true,
  }) {
    _outbox.keep(_account.id, game, progress, pending: pending);
    return this;
  }

  /// The guest has [progress] in [game]: it never syncs (RN-COM-81, D-209).
  SyncTestApi givenTheGuestHas(GameKey game, VariantProgress progress) {
    _outbox.keep(ProfileId.guest, game, progress, pending: false);
    return this;
  }

  /// Another account that used this device has [progress] in [game],
  /// still pending: it waits for that account to sign in again.
  SyncTestApi givenAnotherAccountHas(GameKey game, VariantProgress progress) {
    _outbox.keep(_otherAccount, game, progress);
    return this;
  }

  /// The guest is playing, with [progress] in [game] marked as pending, as
  /// no save of the guest does (D-209): the use case still sends nothing.
  SyncTestApi givenTheGuestPlaysWithPending(
    GameKey game,
    VariantProgress progress,
  ) {
    _outbox.keep(ProfileId.guest, game, progress);
    _active = ProfileMother.guest();
    return this;
  }

  /// After consolidating, the server keeps [progress] in [game] (another
  /// device of the account sent it before, RN-COM-83).
  SyncTestApi givenTheServerKeeps(GameKey game, VariantProgress progress) {
    _api.consolidated[game] = progress;
    return this;
  }

  /// While the request travels, the player gets [progress] in [game] on the
  /// device.
  SyncTestApi givenThePlayerImprovesWhileItIsSent(
    GameKey game,
    VariantProgress progress,
  ) {
    _api.whilePushing = () => _outbox.keep(_account.id, game, progress);
    return this;
  }

  /// The API cannot be reached: the gateway throws [failure].
  SyncTestApi givenTheApiFails(AppException failure) {
    _api.failure = failure;
    return this;
  }

  /// The API cannot be reached for [game] only: its request throws
  /// [failure], and the other games go through.
  SyncTestApi givenTheApiFailsFor(GameKey game, AppException failure) {
    _api
      ..failure = failure
      ..failingGames.add(game.gameId);
    return this;
  }

  /// The [requestNumber]-th `push` request (1-based) throws [failure], while
  /// earlier and later requests succeed.
  SyncTestApi givenTheApiFailsOnRequest(
    int requestNumber,
    AppException failure,
  ) {
    _api
      ..failure = failure
      ..failOnPush = requestNumber;
    return this;
  }

  /// The server keeps [progress] in [game]: what a download gives
  /// (RN-COM-90).
  SyncTestApi givenTheServerHas(GameKey game, VariantProgress progress) {
    final index = _api.stored.indexWhere((all) => all.gameId == game.gameId);
    final before = index < 0 ? null : _api.stored[index];
    final games = GameProgress(game.gameId, {
      ...?before?.sections,
      game.topologyId: progress,
    });
    if (index < 0) {
      _api.stored.add(games);
    } else {
      _api.stored[index] = games;
    }
    return this;
  }

  /// Every game compares its attempts by [rule] (D-213).
  SyncTestApi givenTheBestAttemptIsBy(IProgressModel<LevelAttempt> rule) {
    _rule = rule;
    return this;
  }

  /// The app does not play [game] by levels: it has no rule of the best
  /// attempt (D-224).
  SyncTestApi givenTheGameHasNoRuleOfTheBestAttempt(GameKey game) {
    _rules[game.gameId] = null;
    return this;
  }

  /// While the download travels, the account signs out and another one
  /// signs in.
  SyncTestApi givenAnotherAccountSignsInWhileItIsDownloaded() {
    _switchWhilePulling = true;
    return this;
  }

  /// The account signed in and its progress is downloaded.
  Future<void> whenTheProgressIsDownloaded() async {
    final profiles = FakeProfileRepository(
      guestCreatedAt: ProfileMother.createdAt,
      active: _active,
    );
    if (_switchWhilePulling) {
      _api.whilePulling = () =>
          profiles.activate(ProfileMother.account(id: _otherAccount.value));
    }
    final pull = PullProgressUseCase(
      _api,
      _outbox.repository,
      _outbox,
      _Rules(_rules, _rule),
      profiles,
      FakeUnitOfWork(),
      FakeWalletGateway(),
      FakeSpendLedgerRepository(),
      FakeWalletSnapshotRepository(),
      FakeClock(),
    );
    try {
      _pulled = await pull.execute(());
    } on Object catch (error) {
      _error = error;
    }
  }

  /// While the first request of the sync travels, the account signs out
  /// and another one signs in (D-237).
  SyncTestApi givenAnotherAccountSignsInWhileItIsSent() {
    _switchWhilePushing = true;
    return this;
  }

  /// The progress of the account is synced.
  Future<void> whenTheProgressIsSynced() async {
    _error = null;
    _result = null;
    final profiles = FakeProfileRepository(
      guestCreatedAt: ProfileMother.createdAt,
      active: _active,
    );
    if (_switchWhilePushing) {
      _api.whilePushing = () =>
          profiles.keep(ProfileMother.account(id: _otherAccount.value));
    }
    final sync = SyncProgressUseCase(
      _api,
      _outbox,
      profiles,
      FakeWalletGateway(),
      FakeSpendLedgerRepository(),
      FakeWalletSnapshotRepository(),
      FakeClock(),
      FakeUnitOfWork(),
    );
    try {
      _result = await sync.execute(());
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The API got [requests], in this order, and nothing else.
  void thenTheApiReceived(List<GameProgress> requests) {
    expect(_api.pushed, requests);
  }

  /// Every request received by the API satisfies [check], and at least one was sent.
  void thenEveryRequestSatisfies(void Function(GameProgress request) check) {
    expect(_api.pushed, isNotEmpty);
    for (final request in _api.pushed) {
      check(request);
    }
  }

  /// Nothing reached the API.
  void thenNothingReachedTheApi() {
    expect(_api.pushed, isEmpty);
  }

  /// The account has [progress] in [game] on the device.
  void thenTheDeviceHas(GameKey game, VariantProgress progress) {
    expect(_outbox.progressOf(_account.id, game), progress);
  }

  /// The account has nothing in [game] on the device.
  void thenTheDeviceHasNothingIn(GameKey game) {
    expect(_outbox.progressOf(_account.id, game), isNull);
  }

  /// The download took [count] results from the server.
  void thenTheDownloadTook(int count) {
    expect(_error, isNull, reason: 'the use case threw $_error');
    expect(_pulled, Right<AppFailure, int>(count));
  }

  /// Nothing of the account in [game] is pending.
  void thenNothingIsPendingIn(GameKey game) {
    expect(_outbox.pendingOf(_account.id, game), isEmpty);
  }

  /// [results] of the account in [game] are pending, and no other one.
  void thenStillPendingIn(GameKey game, Set<ResultKey> results) {
    expect(_outbox.pendingOf(_account.id, game), results);
  }

  /// The sync reports [report].
  void thenTheReportIs(SyncReport report) {
    expect(_error, isNull, reason: 'the use case threw $_error');
    expect(_result, Right<AppFailure, SyncReport>(report));
  }

  /// What the gateway threw came out of the use case, for the exception
  /// aspect to turn into a failure (D-161).
  void thenTheFailureComesThrough(AppException failure) {
    expect(_error, same(failure));
  }

  /// The other account still has [progress] in [game], pending.
  void thenTheOtherAccountStillWaits(GameKey game, VariantProgress progress) {
    expect(_outbox.progressOf(_otherAccount, game), progress);
    expect(_outbox.pendingOf(_otherAccount, game), isNotEmpty);
  }

  /// The progress of the guest in [game] is still [progress].
  void thenTheGuestStillHas(GameKey game, VariantProgress progress) {
    expect(_outbox.progressOf(ProfileId.guest, game), progress);
  }
}

/// The rule of the best attempt of each game: [_byGame] names the ones that
/// differ from [_rule], and `null` a game without levels.
final class _Rules implements IProgressModels {
  const _Rules(this._byGame, this._rule);

  final Map<String, IProgressModel<LevelAttempt>?> _byGame;
  final IProgressModel<LevelAttempt> _rule;

  @override
  IProgressModel<LevelAttempt>? of(String gameId) =>
      _byGame.containsKey(gameId) ? _byGame[gameId] : _rule;
}
