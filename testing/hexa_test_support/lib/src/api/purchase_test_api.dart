import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_economy_files.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_unit_of_work.dart';
import '../application/fake_wallet_snapshot_repository.dart';
import '../engine/fake_clock.dart';
import '../mothers/economy_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/shop_mother.dart';

/// The shop as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1): what
/// `PurchaseItemUseCase` does.
///
/// A test only says what happens: `given…` sets the honey of the account
/// and what it already spent, and returns this API so the calls chain; a
/// single `when…` buys items; `then…` checks the wallet and the history
/// after it. This class builds the use case and its doubles (D-56). The
/// account is the active profile and the catalog the one of [ShopMother];
/// it earned [balance] jars unless a `given…` says otherwise.
final class PurchaseTestApi {
  static final _account = ProfileMother.account();

  final _profiles = FakeProfileRepository(active: ProfileMother.account());
  final _ledger = FakeSpendLedgerRepository();
  final _snapshots = FakeWalletSnapshotRepository();
  final _unitOfWork = FakeUnitOfWork();
  ShopCatalog _catalog = ShopMother.catalog();
  int _nextSpend = 1;

  Wallet? _wallet;
  final _failures = <AppFailure>[];
  Object? _error;

  /// The account has [jars] jars to spend (RN-ECO-21).
  PurchaseTestApi givenTheBalanceIs(int jars) {
    _snapshots.write(_account.id, EconomyMother.serverWallet(earned: jars));
    return this;
  }

  /// The account already spent [entries].
  PurchaseTestApi givenTheSpends(List<SpendEntry> entries) {
    _ledger.keep(_account.id, entries);
    return this;
  }

  /// The shop also sells the bee eye and its pack (RN-TND-02).
  PurchaseTestApi givenTheShopSellsTheEyePack() {
    _catalog = ShopMother.catalogWithEyePack();
    return this;
  }

  /// The device cannot write the spend (D-39).
  PurchaseTestApi givenTheDeviceCannotWriteTheSpend() {
    _ledger.failAppends = true;
    return this;
  }

  /// The items [ids] are bought, one after the other.
  Future<void> whenTheItemsAreBought(List<String> ids) async {
    final getWallet = GetWalletUseCase(
      _profiles,
      FakeProgressRepository(),
      FakeLevelRepository(),
      _ledger,
      _snapshots,
      FakeEconomyConfig(EconomyMother.config()),
      FakeShopCatalog(_catalog),
    );
    final purchase = PurchaseItemUseCase(
      _profiles,
      getWallet,
      FakeShopCatalog(_catalog),
      _ledger,
      _unitOfWork,
      FakeClock(),
      () => 'spend-${_nextSpend++}',
    );
    try {
      for (final id in ids) {
        switch (await purchase.execute(PurchaseItem(id))) {
          case Left(:final value):
            _failures.add(value);
          case Right():
        }
      }
    } on AppException catch (error) {
      _error = error;
    }
    _wallet = await getWallet.forProfile(_account.id);
  }

  /// The balance is [balance] jars (RN-ECO-21).
  void thenTheBalanceIs(int balance) {
    expect(_read.balance, balance);
  }

  /// The inventory has [units] of [key] (RN-ECO-21).
  void thenTheUnitsOf(String key, int units) {
    expect(_read.units(key), units);
  }

  /// The last purchase was rejected by the rule [code] (RN-TND-03, 12).
  void thenItIsRejectedWith(String code) {
    expect(_failures.lastOrNull, RuleFailure(code));
  }

  /// Every purchase worked.
  void thenNothingIsRejected() {
    expect(_failures, isEmpty);
    expect(_error, isNull);
  }

  /// The spend waits to be sent to the server (RN-TND-11, RN-ECO-30).
  Future<void> thenTheSpendWaitsToBeSent() async {
    expect(await _ledger.pending(_account.id), hasLength(1));
  }

  /// The purchase failed with a [PersistenceException] and the unit of
  /// work ended with the error, so the database undoes it (RN-TND-10,
  /// D-171).
  void thenItFailsAndTheUnitIsUndone() {
    expect(_error, isA<PersistenceException>());
    expect(_unitOfWork.failed, 1);
  }

  Wallet get _read =>
      _wallet ?? (throw StateError('nothing was bought in this test'));
}
