import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_economy_files.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_logger.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_wallet_snapshot_repository.dart';
import '../application/in_memory_theme_repository.dart';
import '../mothers/economy_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/shop_mother.dart';
import '../mothers/spend_entry_mother.dart';

/// The theme of the player as a test sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): what `GetThemeUseCase` and `SelectThemeUseCase` do.
///
/// `given…` sets who plays and what each profile bought, a single `when…`
/// reads or selects, and `then…` checks the choice. The catalog is the one
/// of [ShopMother].
final class ThemeTestApi {
  static final _account = ProfileMother.account();

  final _profiles = FakeProfileRepository(active: ProfileMother.account());
  final _ledger = FakeSpendLedgerRepository();
  final _themes = InMemoryThemeRepository();

  CosmeticChoice? _choice;
  AppFailure? _failure;
  Object? _error;

  /// The account bought the item [id].
  ThemeTestApi givenTheAccountBought(String id) {
    _ledger.keep(_account.id, [SpendEntryMother.purchase(id, jars: 100)]);
    return this;
  }

  /// The account had chosen the theme [id].
  ThemeTestApi givenTheAccountChose(String id) {
    _themes.seed(_account.id, id);
    return this;
  }

  /// The guest plays now, on the same device (RN-ECO-36).
  ThemeTestApi givenTheGuestPlays() {
    _profiles.keep(ProfileMother.guest());
    return this;
  }

  /// The device cannot keep the choice (D-39).
  ThemeTestApi givenTheDeviceCannotKeepTheTheme() {
    _themes.failing = true;
    return this;
  }

  /// The theme of the active profile is read.
  Future<void> whenTheThemeIsRead() => _run(
    () =>
        _wrapped(GetThemeUseCase(_profiles, _wallet, _catalog, _themes))
            .execute(()),
  );

  /// The player selects the theme [id], or the default one with `null`.
  Future<void> whenTheThemeIsSelected(String? id) => _run(
    () =>
        _wrapped(SelectThemeUseCase(_profiles, _wallet, _catalog, _themes))
            .execute(SelectTheme(id)),
  );

  /// The theme shown is [id], or the default one with `null`.
  void thenTheThemeIs(String? id) {
    expect(_error, isNull);
    expect(_read.selected?.id, id);
  }

  /// The player can choose [ids], apart from the default theme.
  void thenTheOwnedThemesAre(List<String> ids) {
    expect([for (final item in _read.owned) item.id], ids);
  }

  /// The selection was rejected by the rule [code] (RN-TND-20).
  void thenItIsRejectedWith(String code) {
    expect(_failure, RuleFailure(code));
  }

  /// The account keeps the theme [id].
  void thenTheAccountKeeps(String? id) {
    expect(_themes.kept(_account.id), id);
  }

  /// The guest keeps the theme [id].
  void thenTheGuestKeeps(String? id) {
    expect(_themes.kept(ProfileId.guest), id);
  }

  /// The read or the selection failed with a [PersistenceException].
  void thenItFailsToKeep() {
    expect(_failure, isA<PersistenceFailure>());
  }

  final _catalog = FakeShopCatalog(ShopMother.catalog());

  GetWalletUseCase get _wallet => GetWalletUseCase(
    _profiles,
    FakeProgressRepository(),
    FakeLevelRepository(),
    _ledger,
    FakeWalletSnapshotRepository(),
    FakeEconomyConfig(EconomyMother.config()),
    _catalog,
  );

  ICommandService<C, CosmeticChoice> _wrapped<C>(
    ICommandService<C, CosmeticChoice> service,
  ) => ExceptionAspect(service, FakeLogger(), name: 'Theme');

  Future<void> _run(
    Future<Either<AppFailure, CosmeticChoice>> Function() action,
  ) async {
    switch (await action()) {
      case Left(:final value):
        _failure = value;
      case Right(:final value):
        _choice = value;
    }
  }

  CosmeticChoice get _read =>
      _choice ?? (throw StateError('no theme was read in this test'));
}
