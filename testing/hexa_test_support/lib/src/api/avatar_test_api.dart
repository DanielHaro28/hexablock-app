import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_economy_files.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_logger.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_wallet_snapshot_repository.dart';
import '../mothers/economy_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/shop_mother.dart';
import '../mothers/spend_entry_mother.dart';

/// The avatar of the player as a test sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): what `GetAvatarUseCase` and `SelectAvatarUseCase` do.
///
/// `given…` sets who plays and what each profile bought, a single `when…`
/// reads or selects, and `then…` checks the choice. The catalog is the one
/// of [ShopMother].
final class AvatarTestApi {
  static final _account = ProfileMother.account();

  final _profiles = FakeProfileRepository(active: ProfileMother.account());
  final _ledger = FakeSpendLedgerRepository();
  final _catalog = FakeShopCatalog(ShopMother.catalog());

  CosmeticChoice? _choice;
  AppFailure? _failure;

  /// The account bought the item [id].
  AvatarTestApi givenTheAccountBought(String id) {
    _ledger.keep(_account.id, [SpendEntryMother.purchase(id, jars: 40)]);
    return this;
  }

  /// The account had chosen the avatar [id].
  AvatarTestApi givenTheAccountChose(String id) {
    _profiles.wear(_account.id, id);
    return this;
  }

  /// The guest plays now, on the same device (RN-ECO-36).
  AvatarTestApi givenTheGuestPlays() {
    _profiles.keep(ProfileMother.guest());
    return this;
  }

  /// The avatar of the active profile is read.
  Future<void> whenTheAvatarIsRead() =>
      _run(_wrapped(GetAvatarUseCase(_profiles, _wallet, _catalog)).execute(()));

  /// The player selects the avatar [id], or none with `null`.
  Future<void> whenTheAvatarIsSelected(String? id) => _run(
    _wrapped(
      SelectAvatarUseCase(_profiles, _wallet, _catalog),
    ).execute(SelectAvatar(id)),
  );

  /// The avatar shown is [id], or none with `null`.
  void thenTheAvatarIs(String? id) {
    expect(_read.selected?.id, id);
  }

  /// The player can choose [ids].
  void thenTheOwnedAvatarsAre(List<String> ids) {
    expect([for (final item in _read.owned) item.id], ids);
  }

  /// The selection was rejected by the rule [code] (RN-TND-21).
  void thenItIsRejectedWith(String code) {
    expect(_failure, RuleFailure(code));
  }

  /// The account keeps the avatar [id].
  void thenTheAccountKeeps(String? id) {
    expect(_profiles.stored[_account.id]?.avatarId, id);
  }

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
  ) => ExceptionAspect(service, FakeLogger(), name: 'Avatar');

  Future<void> _run(Future<Either<AppFailure, CosmeticChoice>> result) async {
    switch (await result) {
      case Left(:final value):
        _failure = value;
      case Right(:final value):
        _choice = value;
    }
  }

  CosmeticChoice get _read =>
      _choice ?? (throw StateError('no avatar was read in this test'));
}
