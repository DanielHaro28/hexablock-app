import '../command_service.dart';
import '../cosmetic_choice.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/profile_repository.dart';
import '../ports/shop_catalog.dart';
import '../shop.dart';
import 'get_wallet_use_case.dart';

/// The command to wear the avatar [itemId], or none when it is `null`
/// (RN-TND-21).
final class SelectAvatar {
  /// Selects the avatar [itemId].
  const SelectAvatar(this.itemId);

  /// The `id` of the avatar in the catalog, or `null` for none.
  final String? itemId;
}

/// Keeps the avatar the active profile chose and returns the choice as it is
/// now (RN-TND-21).
///
/// Only an avatar of the inventory, or none, can be chosen: anything else is
/// a [RuleFailure] ([avatarNotOwned]) and nothing changes.
final class SelectAvatarUseCase
    implements ICommandService<SelectAvatar, CosmeticChoice> {
  /// Keeps in [_profiles] the choice of the active profile, checked against
  /// the avatars of [_catalog] in its wallet, read with [_wallet].
  SelectAvatarUseCase(this._profiles, this._wallet, this._catalog);

  /// The item is not an avatar of the inventory.
  static const avatarNotOwned = 'avatar-not-owned';

  final IProfileRepository _profiles;
  final GetWalletUseCase _wallet;
  final IShopCatalog _catalog;

  @override
  Future<Either<AppFailure, CosmeticChoice>> execute(
    SelectAvatar command,
  ) async {
    final profile = (await _profiles.active()).id;
    final owned = CosmeticChoice.ownedIn(
      await _catalog.read(),
      await _wallet.forProfile(profile),
      ShopItemKind.avatar,
    );
    final selected = owned.where((item) => item.id == command.itemId);
    if (command.itemId != null && selected.isEmpty) {
      return const Left(RuleFailure(avatarNotOwned));
    }
    await _profiles.chooseAvatar(profile, command.itemId);
    return Right(
      CosmeticChoice(selected: selected.firstOrNull, owned: owned),
    );
  }
}
