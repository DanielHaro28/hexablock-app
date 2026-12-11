import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_economy_files.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_wallet_snapshot_repository.dart';
import '../mothers/economy_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/shop_mother.dart';

/// The wallet of the active profile as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): what `GetWalletUseCase` reads.
///
/// A test only says what happens: `given…` sets what the device keeps (the
/// progress, the levels, the spend history and the last wallet of the
/// server) and returns this API so the calls chain; `when…` reads the
/// wallet; `then…` checks what it says. This class builds the use case and
/// its doubles (D-56). The economy is the one of [EconomyMother] on its
/// fake games, and the catalog the one of [ShopMother]. The guest is the
/// active profile unless a `given…` signs the account in.
final class WalletTestApi {
  /// The account of the tests.
  static final ProfileId account = ProfileMother.account().id;

  /// Another profile of the device.
  static const ProfileId otherProfile = ProfileId('someone');

  Profile _active = ProfileMother.guest();
  final _progress = <(ProfileId, GameKey), VariantProgress>{};
  final _bundled = <LevelDefinition>[];
  final _downloaded = <LevelDefinition>[];
  final _spent = <ProfileId, List<SpendEntry>>{};
  final _sent = <ProfileId, WalletSnapshot>{};
  bool _fails = false;

  Wallet? _wallet;
  Object? _error;

  /// The account is the active profile.
  WalletTestApi givenTheAccountIsActive() {
    _active = ProfileMother.account();
    return this;
  }

  /// The active profile has [progress] in [game].
  WalletTestApi givenTheProgress(GameKey game, VariantProgress progress) {
    _progress[(_active.id, game)] = progress;
    return this;
  }

  /// The app bundles [levels].
  WalletTestApi givenTheBundledLevels(List<LevelDefinition> levels) {
    _bundled.addAll(levels);
    return this;
  }

  /// The device downloaded [levels] (LVL-01).
  WalletTestApi givenTheDownloadedLevels(List<LevelDefinition> levels) {
    _downloaded.addAll(levels);
    return this;
  }

  /// The active profile spent [entries].
  WalletTestApi givenTheSpends(List<SpendEntry> entries) =>
      _givenSpends(_active.id, entries);

  /// Another profile of the device spent [entries].
  WalletTestApi givenAnotherProfileSpent(List<SpendEntry> entries) =>
      _givenSpends(otherProfile, entries);

  /// The server sent [snapshot] as the wallet of the account (RN-ECO-31).
  WalletTestApi givenTheServerSentTheWallet(WalletSnapshot snapshot) {
    _sent[account] = snapshot;
    return this;
  }

  /// The device cannot be read (D-39).
  WalletTestApi givenTheDeviceFails() {
    _fails = true;
    return this;
  }

  WalletTestApi _givenSpends(ProfileId profile, List<SpendEntry> entries) {
    (_spent[profile] ??= []).addAll(entries);
    return this;
  }

  /// The wallet of the active profile is read.
  Future<void> whenTheWalletIsRead() async {
    final getWallet = GetWalletUseCase(
      FakeProfileRepository(active: _active),
      FakeProgressRepository(_progress),
      FakeLevelRepository(bundled: _bundled, downloaded: _downloaded),
      FakeSpendLedgerRepository(_spent)..fails = _fails,
      FakeWalletSnapshotRepository(_sent),
      FakeEconomyConfig(EconomyMother.config()),
      FakeShopCatalog(ShopMother.catalog()),
    );
    try {
      _wallet = await getWallet.execute(()).right;
    } on AppException catch (error) {
      _error = error;
    }
  }

  /// The profile earned [earned] jars (RN-ECO-10).
  void thenTheEarnedHoneyIs(int earned) {
    expect(_read.earned, earned);
  }

  /// The profile spent [spent] jars (RN-ECO-21).
  void thenTheSpentHoneyIs(int spent) {
    expect(_read.spent, spent);
  }

  /// The balance is [balance] jars (RN-ECO-21).
  void thenTheBalanceIs(int balance) {
    expect(_read.balance, balance);
  }

  /// The inventory has [units] of [key] (RN-ECO-14, 21).
  void thenTheUnitsOf(String key, int units) {
    expect(_read.units(key), units);
  }

  /// Reading failed with a [PersistenceException], which `ExceptionAspect`
  /// turns into a failure (D-39, D-161).
  void thenItFailsWithAPersistenceException() {
    expect(_error, isA<PersistenceException>());
  }

  Wallet get _read {
    expect(_error, isNull);
    return _wallet ?? (throw StateError('the wallet was not read'));
  }
}
