import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_profile_repository.dart';
import '../application/fake_progress_gateway.dart';
import '../application/fake_sync_outbox.dart';
import '../mothers/profile_mother.dart';

/// Syncing the progress, as a test sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1).
///
/// A test only says what happens: `given…` sets what the device and the
/// server have and returns this API so the calls chain; `when…` syncs;
/// `then…` checks what reached the API, what the device ends up with and
/// what is still pending. This class builds the use case over the outbox
/// and the API in memory (D-56).
///
/// The account of [ProfileMother.account] is the active profile: the
/// `SessionAspect` lets the sync run only with a session (D-174).
final class SyncTestApi {
  static final _account = ProfileMother.account();

  /// Another account that signed in on the same device before.
  static const _otherAccount = ProfileId('user-2');

  final _outbox = FakeSyncOutbox();
  final _api = FakeProgressGateway();
  Profile _active = _account;

  Either<AppFailure, SyncReport>? _result;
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

  /// The progress of the account is synced.
  Future<void> whenTheProgressIsSynced() async {
    final sync = SyncProgressUseCase(
      _api,
      _outbox,
      FakeProfileRepository(
        guestCreatedAt: ProfileMother.createdAt,
        active: _active,
      ),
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

  /// Nothing reached the API.
  void thenNothingReachedTheApi() {
    expect(_api.pushed, isEmpty);
  }

  /// The account has [progress] in [game] on the device.
  void thenTheDeviceHas(GameKey game, VariantProgress progress) {
    expect(_outbox.progressOf(_account.id, game), progress);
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
