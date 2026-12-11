import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/wallet/wallet_cubit.dart';
import 'package:hexablock_app/adapters/presentation/wallet/wallet_state.dart';

/// The presenter of the jar counter as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the spend history of the
/// guest and returns this API so the calls chain; a single `when…` loads
/// the presenter; and `then…` checks what the counter would show. This
/// class builds the presenter and `GetWalletUseCase` with its aspect and
/// the doubles (D-56), as the composition root does. The economy is the one
/// of [EconomyMother]: a profile that never played has 50 jars.
final class WalletCubitTestApi {
  final _spent = <SpendEntry>[];
  final _later = <SpendEntry>[];
  bool _unreadable = false;

  WalletCubit? _cubit;

  /// The guest spent [entries].
  WalletCubitTestApi givenTheGuestSpent(List<SpendEntry> entries) {
    _spent.addAll(entries);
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
    final ledger = FakeSpendLedgerRepository({ProfileId.guest: _spent});
    final cubit = _cubit = WalletCubit(
      ExceptionAspect(
        GetWalletUseCase(
          FakeProfileRepository(),
          FakeProgressRepository(),
          FakeLevelRepository(),
          ledger,
          FakeWalletSnapshotRepository(),
          FakeEconomyConfig(EconomyMother.config()),
          FakeShopCatalog(ShopMother.catalog()),
        ),
        FakeLogger(),
        name: 'GetWallet',
      ),
    );
    addTearDown(cubit.close);
    if (_later.isNotEmpty) {
      await cubit.load();
      for (final entry in _later) {
        await ledger.append(ProfileId.guest, entry);
      }
    }
    ledger.fails = _unreadable;
    await cubit.load();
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

  WalletState get _state =>
      (_cubit ?? (throw StateError('the counter was not loaded'))).state;
}
