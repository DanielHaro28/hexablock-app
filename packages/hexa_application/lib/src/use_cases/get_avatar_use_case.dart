import '../command_service.dart';
import '../cosmetic_choice.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/profile_repository.dart';
import '../ports/shop_catalog.dart';
import '../shop.dart';
import 'get_wallet_use_case.dart';

/// The avatar of the active profile and the ones it can choose (RN-TND-13,
/// 21).
///
/// An avatar counts only while it is in the inventory, as a theme does
/// (`GetThemeUseCase`).
final class GetAvatarUseCase implements ICommandService<(), CosmeticChoice> {
  /// Reads the avatar of the active profile of [_profiles], among the ones
  /// of [_catalog] that its wallet, read with [_wallet], has.
  GetAvatarUseCase(this._profiles, this._wallet, this._catalog);

  final IProfileRepository _profiles;
  final GetWalletUseCase _wallet;
  final IShopCatalog _catalog;

  @override
  Future<Either<AppFailure, CosmeticChoice>> execute(() command) async {
    final profile = await _profiles.active();
    final owned = CosmeticChoice.ownedIn(
      await _catalog.read(),
      await _wallet.forProfile(profile.id),
      ShopItemKind.avatar,
    );
    return Right(
      CosmeticChoice(
        selected: owned
            .where((item) => item.id == profile.avatarId)
            .firstOrNull,
        owned: owned,
      ),
    );
  }
}
