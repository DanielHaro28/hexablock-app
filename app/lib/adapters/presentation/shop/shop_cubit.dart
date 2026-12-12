import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'shop_state.dart';

/// The presenter of the shop (RN-TND-01, 02, 10, 12, ARQ-03 §4): the
/// catalog on sale with what the profile has, and the purchase.
///
/// It holds no rules: the catalog is read with [_catalog], the wallet with
/// [_getWallet] and the purchase, with its checks, is [_purchase]. The jar
/// counter of the rest of the app reads again by itself when a purchase
/// ends (`ReloadWalletAfterChange`).
final class ShopCubit extends Cubit<ShopState> {
  /// A presenter of the shop of [_catalog] that reads the wallet with
  /// [_getWallet] and buys with [_purchase].
  ShopCubit(this._catalog, this._getWallet, this._purchase)
    : super(const ShopLoading());

  final IShopCatalog _catalog;
  final ICommandService<(), Wallet> _getWallet;
  final ICommandService<PurchaseItem, Wallet> _purchase;

  /// Reads the catalog and the wallet of the active profile.
  Future<void> load() async {
    final wallet = await _getWallet.execute(());
    if (isClosed) return;
    switch (wallet) {
      case Right(:final value):
        await _show(value);
      case Left():
        emit(const ShopUnavailable());
    }
  }

  /// Buys the item [itemId] and shows the shop again, with the reason if
  /// the purchase was rejected.
  Future<void> buy(String itemId) async {
    final result = await _purchase.execute(PurchaseItem(itemId));
    if (isClosed) return;
    switch (result) {
      case Right(:final value):
        await _show(value);
      case Left(:final value):
        final rejection = switch (value) {
          RuleFailure(code: PurchaseItemUseCase.itemRetired) =>
            ShopRejection.retired,
          RuleFailure(code: PurchaseItemUseCase.unknownItem) =>
            ShopRejection.unknown,
          RuleFailure(code: PurchaseItemUseCase.alreadyOwned) =>
            ShopRejection.alreadyOwned,
          RuleFailure(code: PurchaseItemUseCase.cannotPay) =>
            ShopRejection.cannotPay,
          _ => ShopRejection.failed,
        };
        final wallet = await _getWallet.execute(());
        if (isClosed) return;
        if (wallet case Right(value: final current)) {
          await _show(current, rejected: rejection);
        } else {
          emit(const ShopUnavailable());
        }
    }
  }

  Future<void> _show(Wallet wallet, {ShopRejection? rejected}) async {
    final catalog = await _catalog.read();
    if (isClosed) return;
    emit(
      ShopReady(
        [
          for (final item in catalog.items)
            ShopEntry(
              item,
              wallet.units(item.inventoryKey),
              affordable: wallet.canPay(item.price),
            ),
        ],
        wallet.balance,
        rejected: rejected,
      ),
    );
  }
}
