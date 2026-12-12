import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/profile_repository.dart';
import '../ports/shop_catalog.dart';
import '../ports/theme_repository.dart';
import '../shop.dart';
import '../theme_choice.dart';
import 'get_wallet_use_case.dart';

/// The command to play with the theme [itemId], or with the default one
/// when it is `null` (RN-TND-20).
final class SelectTheme {
  /// Selects the theme [itemId].
  const SelectTheme(this.itemId);

  /// The `id` of the theme in the catalog, or `null` for the default one.
  final String? itemId;
}

/// Keeps the theme the active profile chose and returns the choice as it is
/// now (RN-TND-20).
///
/// Only the default theme and the themes of the inventory can be chosen:
/// anything else is a [RuleFailure] ([themeNotOwned]) and nothing changes.
final class SelectThemeUseCase
    implements ICommandService<SelectTheme, ThemeChoice> {
  /// Keeps in [_themes] the choice of the active profile of [_profiles],
  /// checked against the themes of [_catalog] in its wallet, read with
  /// [_wallet].
  SelectThemeUseCase(this._profiles, this._wallet, this._catalog, this._themes);

  /// The item is not a theme of the inventory.
  static const themeNotOwned = 'theme-not-owned';

  final IProfileRepository _profiles;
  final GetWalletUseCase _wallet;
  final IShopCatalog _catalog;
  final IThemeRepository _themes;

  @override
  Future<Either<AppFailure, ThemeChoice>> execute(SelectTheme command) async {
    final profile = (await _profiles.active()).id;
    final wallet = await _wallet.forProfile(profile);
    final owned = [
      for (final item in (await _catalog.read()).ofKind(ShopItemKind.theme))
        if (wallet.canUse(item.inventoryKey)) item,
    ];
    final selected = owned.where((item) => item.id == command.itemId);
    if (command.itemId != null && selected.isEmpty) {
      return const Left(RuleFailure(themeNotOwned));
    }
    await _themes.keep(profile, command.itemId);
    return Right(ThemeChoice(selected: selected.firstOrNull, owned: owned));
  }
}
