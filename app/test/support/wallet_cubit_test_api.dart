import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/wallet/wallet_cubit.dart';
import 'package:hexablock_app/adapters/presentation/wallet/wallet_state.dart';
import 'package:hexablock_app/config/reload_wallet_after_change.dart';

/// The presenter of the jar counter as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the spend history of the
/// guest and of the account and who is active, and returns this API so the
/// calls chain; a single `when…` loads the presenter, or loads it and then
/// changes the active profile or its wallet as a sign-in, a sign-out or a
/// sync does, wrapped with `ReloadWalletAfterChange` as the composition
/// root wraps them; and `then…` checks what the counter would show. This
/// class builds the presenter and `GetWalletUseCase` with its aspect and
/// the doubles (D-56), as the composition root does. The economy is the one
/// of [EconomyMother]: a profile that never played has 50 jars.
final class WalletCubitTestApi {
  static final _account = ProfileMother.account();

  final _profiles = FakeProfileRepository();
  final _ledger = FakeSpendLedgerRepository();
  final _snapshots = FakeWalletSnapshotRepository();
  final _later = <SpendEntry>[];
  bool _unreadable = false;
  AppFailure? _changeFails;

  WalletCubit? _cubit;

  /// The guest spent [entries].
  WalletCubitTestApi givenTheGuestSpent(List<SpendEntry> entries) {
    _ledger.keep(ProfileId.guest, entries);
    return this;
  }

  /// The account spent [entries] on this device.
  WalletCubitTestApi givenTheAccountSpent(List<SpendEntry> entries) {
    _ledger.keep(_account.id, entries);
    return this;
  }

  /// The account is signed in: it is the active profile.
  WalletCubitTestApi givenTheAccountIsSignedIn() {
    _profiles.keep(_account);
    return this;
  }

  /// The sign-in, the sign-out or the sync answers [failure], after it
  /// changed the active profile or its wallet.
  WalletCubitTestApi givenTheChangeFailsAfterwards(AppFailure failure) {
    _changeFails = failure;
    return this;
  }

  /// The device cannot read the spend history (D-39).
  WalletCubitTestApi givenTheHistoryCannotBeRead() {
    _unreadable = true;
    return this;
  }

  /// The counter was loaded once, and then the guest spent [entries].
  WalletCubitTestApi givenTheGuestSpentAfterTheCounterWasLoaded(
    List<SpendEntry> entries,
  ) {
    _later.addAll(entries);
    return this;
  }

  /// The presenter is created and loads the wallet.
  Future<void> whenTheCounterIsLoaded() async {
    final cubit = _create(_getWallet());
    if (_later.isNotEmpty) {
      await cubit.load();
      for (final entry in _later) {
        await _ledger.append(ProfileId.guest, entry);
      }
    }
    _ledger.fails = _unreadable;
    await cubit.load();
  }

  /// The counter shows the guest, and then the account signs in
  /// (RN-ECO-34).
  Future<void> whenTheAccountSignsIn() =>
      _whenAfterLoading(() => _profiles.keep(_account));

  /// The counter shows the account, and then it signs out (RN-ECO-36).
  Future<void> whenTheAccountSignsOut() =>
      _whenAfterLoading(() => _profiles.keep(ProfileMother.guest()));

  /// The counter shows the active account, and then a sync keeps the
  /// wallet the server sent for it, which earned [earned] jars
  /// (RN-ECO-31, 40).
  Future<void> whenASyncKeepsTheWalletOfTheServer({required int earned}) =>
      _whenAfterLoading(
        () => _snapshots.write(
          _account.id,
          EconomyMother.serverWallet(earned: earned),
        ),
      );

  /// The counter starts reading the active account, the account signs out
  /// and the counter is read again, and the first read ends after the
  /// second one (RN-ECO-36).
  Future<void> whenTheAccountSignsOutWhileTheCounterReads() async {
    final gate = _HoldFirstAnswer(_getWallet());
    final cubit = _create(gate);
    final first = cubit.load();
    await gate.firstRead;
    _profiles.keep(ProfileMother.guest());
    await cubit.load();
    gate.release();
    await first;
  }

  Future<void> _whenAfterLoading(FutureOr<void> Function() change) async {
    final cubit = _create(_getWallet());
    await cubit.load();
    Future<void>? reloading;
    await ReloadWalletAfterChange(
      _StubChange(change, _changeFails),
      () => reloading = cubit.load(),
    ).execute(());
    await reloading;
  }

  /// The counter shows [balance] jars.
  void thenTheCounterShows(int balance) {
    expect(_state, WalletReady(balance));
  }

  /// The counter says that honey cannot be spent until the balance is 0
  /// again (RN-ECO-41).
  void thenTheCounterSaysHoneyCannotBeSpent() {
    expect(
      _state,
      isA<WalletReady>().having((s) => s.isNegative, 'isNegative', true),
    );
  }

  /// The counter shows nothing (RNF-35).
  void thenTheCounterShowsNothing() {
    expect(_state, const WalletUnknown());
  }

  ICommandService<(), Wallet> _getWallet() => ExceptionAspect(
    GetWalletUseCase(
      _profiles,
      FakeProgressRepository(),
      FakeLevelRepository(),
      _ledger,
      _snapshots,
      FakeEconomyConfig(EconomyMother.config()),
      FakeShopCatalog(ShopMother.catalog()),
    ),
    FakeLogger(),
    name: 'GetWallet',
  );

  WalletCubit _create(ICommandService<(), Wallet> getWallet) {
    if (_cubit != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    final cubit = _cubit = WalletCubit(getWallet);
    addTearDown(cubit.close);
    return cubit;
  }

  WalletState get _state =>
      (_cubit ?? (throw StateError('the counter was not loaded'))).state;
}

/// A sign-in, a sign-out or a sync that does [_change] and answers
/// [_failure], if there is one.
final class _StubChange implements ICommandService<(), ()> {
  _StubChange(this._change, this._failure);

  final FutureOr<void> Function() _change;
  final AppFailure? _failure;

  @override
  Future<Either<AppFailure, ()>> execute(() command) async {
    await _change();
    return switch (_failure) {
      final failure? => Left(failure),
      null => const Right(()),
    };
  }
}

/// [_inner], whose first answer is read at once but given only once
/// [release] is called.
final class _HoldFirstAnswer implements ICommandService<(), Wallet> {
  _HoldFirstAnswer(this._inner);

  final ICommandService<(), Wallet> _inner;
  final _read = Completer<void>();
  final _released = Completer<void>();

  /// Completes once the first answer was read.
  Future<void> get firstRead => _read.future;

  /// Gives the first answer.
  void release() => _released.complete();

  @override
  Future<Either<AppFailure, Wallet>> execute(() command) async {
    final answer = await _inner.execute(command);
    if (_read.isCompleted) return answer;
    _read.complete();
    await _released.future;
    return answer;
  }
}
