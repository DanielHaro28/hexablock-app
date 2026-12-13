import '../command_service.dart';
import '../cosmetic_choice.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/profile_repository.dart';
import '../ports/shop_catalog.dart';
import '../ports/theme_repository.dart';
import '../shop.dart';
import 'get_wallet_use_case.dart';

/// The theme of the active profile and the ones it can choose (RN-TND-13,
/// 20).
///
/// A theme counts only while it is in the inventory: a choice the profile
/// no longer has, such as a purchase the server rejected (RN-ECO-33), reads
/// as the default theme. A retired theme that was bought stays (RN-TND-03).
final class GetThemeUseCase implements ICommandService<(), CosmeticChoice> {
  /// Reads the choice the active profile of [_profiles] kept in [_themes],
  /// among the themes of [_catalog] that its wallet, read with [_wallet],
  /// has.
  GetThemeUseCase(this._profiles, this._wallet, this._catalog, this._themes);

  final IProfileRepository _profiles;
  final GetWalletUseCase _wallet;
  final IShopCatalog _catalog;
  final IThemeRepository _themes;

  @override
  Future<Either<AppFailure, CosmeticChoice>> execute(() command) async {
    final profile = (await _profiles.active()).id;
    final wallet = await _wallet.forProfile(profile);
    final owned = CosmeticChoice.ownedIn(
      await _catalog.read(),
      wallet,
      ShopItemKind.theme,
    );
    final chosen = await _themes.themeOf(profile);
    return Right(
      CosmeticChoice(
        selected: owned.where((item) => item.id == chosen).firstOrNull,
        owned: owned,
      ),
    );
  }
}
