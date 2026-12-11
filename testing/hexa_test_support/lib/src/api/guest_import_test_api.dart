import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/fake_profile_repository.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_sync_outbox.dart';
import '../application/fake_unit_of_work.dart';
import '../mothers/profile_mother.dart';
import '../mothers/progress_mother.dart';

/// Importing the guest's progress into the account, as a test sees it
/// (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the guest and the
/// account have on the device and returns this API so the calls chain;
/// `when…` imports or asks whether there is something to import; `then…`
/// checks what each profile ends up with and what is pending. This class
/// builds the use cases over the device in memory (D-56).
///
/// The account of [ProfileMother.account] is the active profile, as after
/// a sign-in, and every game is played by levels with
/// [ProgressMother.fewestMoves] as its rule of the best attempt, unless a
/// `given…` says otherwise (D-213).
final class GuestImportTestApi {
  static final _account = ProfileMother.account();

  final _device = FakeSyncOutbox();
  final _spends = FakeSpendLedgerRepository();
  final _unitOfWork = FakeUnitOfWork();
  Profile _active = _account;

  final _rules = <String, IProgressModel<LevelAttempt>?>{};
  IProgressModel<LevelAttempt> _rule = ProgressMother.fewestMoves;

  Either<AppFailure, GuestImport>? _imported;
  Either<AppFailure, bool>? _hasProgress;
  Object? _error;

  /// The guest played [progress] in [game] on the device: never pending
  /// (RN-COM-81, D-209).
  GuestImportTestApi givenTheGuestHas(GameKey game, VariantProgress progress) {
    _device.keep(ProfileId.guest, game, progress, pending: false);
    return this;
  }

  /// The guest spent [entries] on the device: they never sync while they
  /// are the guest's (RN-ECO-35).
  GuestImportTestApi givenTheGuestSpent(List<SpendEntry> entries) {
    _spends.keep(ProfileId.guest, entries);
    return this;
  }

  /// The account spent [entries] on the device, already sent.
  GuestImportTestApi givenTheAccountSpent(List<SpendEntry> entries) {
    _spends.keep(_account.id, entries, pending: false);
    return this;
  }

  /// The account has [progress] in [game] on the device, already confirmed
  /// by the server.
  GuestImportTestApi givenTheAccountHas(
    GameKey game,
    VariantProgress progress,
  ) {
    _device.keep(_account.id, game, progress, pending: false);
    return this;
  }

  /// Every game compares its attempts by [rule] (D-213).
  GuestImportTestApi givenTheBestAttemptIsBy(
    IProgressModel<LevelAttempt> rule,
  ) {
    _rule = rule;
    return this;
  }

  /// The app does not play [game] by levels: it has no rule of the best
  /// attempt (D-224).
  GuestImportTestApi givenTheGameHasNoRuleOfTheBestAttempt(GameKey game) {
    _rules[game.gameId] = null;
    return this;
  }

  /// Nobody signed in: the guest is the active profile.
  GuestImportTestApi givenNobodySignedIn() {
    _active = ProfileMother.guest();
    return this;
  }

  /// The device cannot forget the guest's progress: it throws [failure].
  GuestImportTestApi givenTheGuestProgressCannotBeForgotten(
    AppException failure,
  ) {
    _device.failure = failure;
    return this;
  }

  /// The player accepts to import the guest's progress (RN-COM-88).
  Future<void> whenTheGuestProgressIsImported() async {
    final import = ImportGuestProgressUseCase(
      _device.repository,
      _Rules(_rules, _rule),
      FakeProfileRepository(
        guestCreatedAt: ProfileMother.createdAt,
        active: _active,
      ),
      _unitOfWork,
      _spends,
    );
    try {
      _imported = await import.execute(const ImportGuestProgress());
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The app asks whether the guest has progress to import (RN-COM-88).
  Future<void> whenItAsksWhetherTheGuestHasProgress() async {
    _hasProgress = await HasGuestProgressUseCase(_device.repository)
        .execute(const CheckGuestProgress());
  }

  /// The account has [progress] in [game] on the device.
  void thenTheAccountHas(GameKey game, VariantProgress progress) {
    expect(_error, isNull, reason: 'the use case threw $_error');
    expect(_device.progressOf(_account.id, game), progress);
  }

  /// The account has nothing in [game] on the device.
  void thenTheAccountHasNothingIn(GameKey game) {
    expect(_device.progressOf(_account.id, game), isNull);
  }

  /// [results] of the account in [game] are pending, and no other one: the
  /// next sync sends them (RN-COM-86).
  void thenPendingIn(GameKey game, Set<ResultKey> results) {
    expect(_device.pendingOf(_account.id, game), results);
  }

  /// The guest has [progress] in [game] on the device.
  void thenTheGuestHas(GameKey game, VariantProgress progress) {
    expect(_device.progressOf(ProfileId.guest, game), progress);
  }

  /// The guest has nothing in [game] on the device: it was imported
  /// (D-226).
  void thenTheGuestHasNothingIn(GameKey game) {
    expect(_device.progressOf(ProfileId.guest, game), isNull);
  }

  /// The import took [taken] games and shapes of the guest, and [saved]
  /// of them changed the account's progress.
  void thenTheImportTook(int taken, {required int saved}) {
    expect(_error, isNull, reason: 'the use case threw $_error');
    expect(
      _imported,
      Right<AppFailure, GuestImport>(GuestImport(taken: taken, saved: saved)),
    );
  }

  /// What the device threw came out of the use case, for the exception
  /// aspect to turn into a failure (D-161), and the database undoes the
  /// unit of work (D-158).
  void thenTheFailureComesThroughAndNothingIsKept(AppException failure) {
    expect(_error, same(failure));
    expect(_unitOfWork.failed, 1);
  }

  /// The account's spend history is [entries], in this order, and
  /// [pending] of them wait for the next sync (RN-ECO-35).
  Future<void> thenTheAccountSpendsAre(
    List<SpendEntry> entries, {
    required List<SpendEntry> pending,
  }) async {
    expect(_error, isNull, reason: 'the use case threw $_error');
    expect(await _spends.all(_account.id), entries);
    expect(await _spends.pending(_account.id), pending);
  }

  /// The guest's spend history is [entries].
  Future<void> thenTheGuestSpendsAre(List<SpendEntry> entries) async {
    expect(await _spends.all(ProfileId.guest), entries);
  }

  /// The app learns that the guest [has] progress to import, or not.
  void thenTheGuestHasProgress({required bool has}) {
    expect(_hasProgress, Right<AppFailure, bool>(has));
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
