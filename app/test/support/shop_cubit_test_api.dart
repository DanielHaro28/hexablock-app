import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/shop/shop_cubit.dart';
import 'package:hexablock_app/adapters/presentation/shop/shop_state.dart';

/// The presenter of the shop as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the honey of the account
/// and what it has bought, and returns this API so the calls chain; a
/// single `when…` opens the shop, or opens it and then buys; and `then…`
/// checks what the shop shows. This class builds the presenter and the use
/// cases with their aspect and the doubles (D-56), as the composition root
/// does. The account is the active profile and the catalog the one of
/// [ShopMother].
final class ShopCubitTestApi {
  static final _account = ProfileMother.account();

  final _profiles = FakeProfileRepository(active: ProfileMother.account());
  final _ledger = FakeSpendLedgerRepository();
  final _snapshots = FakeWalletSnapshotRepository();
  final _catalog = FakeShopCatalog(ShopMother.catalog());
  ShopCubit? _cubit;

  /// The account has [jars] jars to spend.
  ShopCubitTestApi givenTheBalanceIs(int jars) {
    _snapshots.write(_account.id, EconomyMother.serverWallet(earned: jars));
    return this;
  }

  /// The account bought [entries].
  ShopCubitTestApi givenTheAccountSpent(List<SpendEntry> entries) {
    _ledger.keep(_account.id, entries);
    return this;
  }

  /// The device cannot read the spend history (D-39).
  ShopCubitTestApi givenTheHistoryCannotBeRead() {
    _ledger.fails = true;
    return this;
  }

  /// The shop is opened.
  Future<void> whenTheShopIsOpened() async {
    await _create().load();
  }

  /// The shop is opened and then the item [id] is bought.
  Future<void> whenTheItemIsBought(String id) async {
    final cubit = _create();
    await cubit.load();
    await cubit.buy(id);
  }

  /// The shop lists the ids [ids], in this order (RN-TND-02).
  void thenTheShopLists(List<String> ids) {
    expect([for (final entry in _ready.entries) entry.item.id], ids);
  }

  /// The shop shows [balance] jars (RN-ECO-40).
  void thenTheBalanceIs(int balance) {
    expect(_ready.balance, balance);
  }

  /// The item [id] is owned, so the shop does not sell it again
  /// (RN-TND-12).
  void thenTheItemIsOwned(String id) {
    expect(_entry(id).owned, isTrue);
  }

  /// The item [id] is not owned.
  void thenTheItemIsNotOwned(String id) {
    expect(_entry(id).owned, isFalse);
  }

  /// The purchase was rejected because of [reason].
  void thenThePurchaseIsRejectedBecause(ShopRejection reason) {
    expect(_ready.rejected, reason);
  }

  /// The purchase was not rejected.
  void thenThePurchaseIsNotRejected() {
    expect(_ready.rejected, isNull);
  }

  /// The shop shows nothing (RNF-35).
  void thenTheShopShowsNothing() {
    expect(_state, const ShopUnavailable());
  }

  ShopCubit _create() {
    if (_cubit != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    final getWallet = GetWalletUseCase(
      _profiles,
      FakeProgressRepository(),
      FakeLevelRepository(),
      _ledger,
      _snapshots,
      FakeEconomyConfig(EconomyMother.config()),
      _catalog,
    );
    var spends = 0;
    final cubit = _cubit = ShopCubit(
      _catalog,
      ExceptionAspect(getWallet, FakeLogger(), name: 'GetWallet'),
      ExceptionAspect(
        PurchaseItemUseCase(
          _profiles,
          getWallet,
          _catalog,
          _ledger,
          FakeUnitOfWork(),
          FakeClock(),
          () => 'spend-${spends++}',
        ),
        FakeLogger(),
        name: 'PurchaseItem',
      ),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  ShopEntry _entry(String id) => _ready.entries.firstWhere(
    (entry) => entry.item.id == id,
    orElse: () => fail('the shop does not list $id'),
  );

  ShopReady get _ready => switch (_state) {
    final ShopReady ready => ready,
    final other => fail('the shop shows $other'),
  };

  ShopState get _state =>
      (_cubit ?? (throw StateError('the shop was not opened'))).state;
}
