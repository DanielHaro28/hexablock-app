import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../level.dart';
import '../ports/economy_config.dart';
import '../ports/level_repository.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_repository.dart';
import '../ports/shop_catalog.dart';
import '../ports/spend_ledger_repository.dart';
import '../ports/wallet_snapshot_repository.dart';
import '../progress.dart';
import '../reward_policy.dart';
import '../wallet.dart';
import '../wallet_reader.dart';

/// The wallet of the active profile: its balance, earned and spent honey
/// and its inventory, for the jar counter, the power bar and the shop
/// (RN-ECO-21, 40, ARQ-03 §3.1). It changes nothing.
///
/// The earned honey is a function of the profile's progress (RN-ECO-10):
/// [RewardPolicy] over every game it played, with the levels the device
/// has (bundled and downloaded) to read what a level pays. With an
/// account, the server rules (RN-ECO-31): if the last wallet it sent
/// earned more than the device computes (progress of another phone not
/// downloaded yet), that one counts. Both only grow (RN-ECO-12), so the
/// higher one is never stale. The gifts of the achievements are the ones
/// of the progress of the device. The spent honey and the inventory come
/// from the spend history of the profile (RN-ECO-20, 21).
///
/// It knows no game: which games pay, and how, is in the configuration
/// (RNF-07, D-274).
final class GetWalletUseCase
    implements ICommandService<(), Wallet>, IWalletReader {
  /// Reads the wallet of the active profile of [_profiles] from its
  /// [_progress], the [_levels] of the device, its [_ledger] and the last
  /// wallet of the server in [_snapshots], with the [_economy]
  /// configuration and the shop [_catalog].
  GetWalletUseCase(
    this._profiles,
    this._progress,
    this._levels,
    this._ledger,
    this._snapshots,
    this._economy,
    this._catalog,
  );

  final IProfileRepository _profiles;
  final IProgressRepository _progress;
  final ILevelRepository _levels;
  final ISpendLedgerRepository _ledger;
  final IWalletSnapshotRepository _snapshots;
  final IEconomyConfig _economy;
  final IShopCatalog _catalog;

  @override
  Future<Either<AppFailure, Wallet>> execute(() command) async =>
      Right(await forProfile((await _profiles.active()).id));

  /// Reads the wallet of a specific profile, such as the owner of a game.
  @override
  Future<Wallet> forProfile(ProfileId profile) async {
    final progress = await _progress.all(profile);
    final levels = [
      for (final MapEntry(key: game, value: played) in progress.entries)
        if (played case LevelsProgress())
          ...joinLevels(
            await _levels.bundled(game),
            await _levels.downloaded(game),
          ),
    ];
    final local = RewardPolicy.of(
      progress,
      levels: levels,
      config: await _economy.read(),
    );
    final earnings = switch (await _snapshots.read(profile)) {
      final server? when server.earned > local.earned => Earnings(
        server.earned,
        local.gifts,
      ),
      _ => local,
    };
    return Wallet.of(
      earnings: earnings,
      entries: await _ledger.all(profile),
      catalog: await _catalog.read(),
    );
  }
}
