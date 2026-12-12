import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/clock.dart';
import '../ports/profile_repository.dart';
import '../ports/shop_catalog.dart';
import '../ports/spend_ledger_repository.dart';
import '../ports/unit_of_work.dart';
import '../wallet.dart';
import 'get_wallet_use_case.dart';

/// The command to buy the shop item [itemId] (RN-TND-10).
final class PurchaseItem {
  /// Buys the item [itemId].
  const PurchaseItem(this.itemId);

  /// The `id` of the item in the catalog (RN-TND-03).
  final String itemId;
}

/// Buys an item of the shop with honey and returns the wallet that is left
/// (RN-TND-10 to 13, RN-ECO-22).
///
/// It rejects with a [RuleFailure] an item the catalog does not know
/// ([unknownItem]), one that is no longer sold ([itemRetired], RN-TND-03),
/// a theme or an avatar the profile already has ([alreadyOwned],
/// RN-TND-12) and a price the balance does not reach ([cannotPay],
/// RN-ECO-22). Otherwise it checks the balance, writes the spend and the
/// item enters the inventory (the inventory is the sum of the history,
/// RN-ECO-21) in one unit of work, so nothing stays if something fails.
/// It needs no connection: the entry waits to be sent (RN-TND-11).
final class PurchaseItemUseCase
    implements ICommandService<PurchaseItem, Wallet> {
  /// Buys for the active profile of [_profiles], reading its wallet with
  /// [_wallet] and the item in [_catalog], and writing the spend in
  /// [_ledger] inside [_unitOfWork], dated by [_clock] with the id
  /// [_newSpendId] makes.
  PurchaseItemUseCase(
    this._profiles,
    this._wallet,
    this._catalog,
    this._ledger,
    this._unitOfWork,
    this._clock,
    this._newSpendId,
  );

  /// The catalog does not have the item.
  static const unknownItem = 'unknown-item';

  /// The item is no longer sold: «Este artículo ya no se vende».
  static const itemRetired = 'item-retired';

  /// A theme or an avatar is bought only once.
  static const alreadyOwned = 'already-owned';

  /// The balance does not reach the price.
  static const cannotPay = 'cannot-pay';

  final IProfileRepository _profiles;
  final GetWalletUseCase _wallet;
  final IShopCatalog _catalog;
  final ISpendLedgerRepository _ledger;
  final IUnitOfWork _unitOfWork;
  final IClock _clock;
  final String Function() _newSpendId;

  @override
  Future<Either<AppFailure, Wallet>> execute(PurchaseItem command) =>
      _unitOfWork.runEither(() async {
        final item = (await _catalog.read()).byId(command.itemId);
        if (item == null) return const Left(RuleFailure(unknownItem));
        if (item.retired) return const Left(RuleFailure(itemRetired));

        final profile = (await _profiles.active()).id;
        final wallet = await _wallet.forProfile(profile);
        if (item.isUnique && wallet.canUse(item.inventoryKey)) {
          return const Left(RuleFailure(alreadyOwned));
        }
        if (!wallet.canPay(item.price)) {
          return const Left(RuleFailure(cannotPay));
        }

        await _ledger.append(
          profile,
          SpendEntry(
            id: _newSpendId(),
            kind: SpendKind.purchase,
            item: item.id,
            jars: item.price,
            units: item.units,
            createdAt: _clock.now(),
          ),
        );
        return Right(await _wallet.forProfile(profile));
      });
}
