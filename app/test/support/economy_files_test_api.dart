import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/mappers/shop_catalog_mapper.dart';
import 'package:hexablock_app/frameworks/persistence/asset_economy_config.dart';
import 'package:hexablock_app/frameworks/persistence/asset_shop_catalog.dart';

import 'fake_asset_bundle.dart';

/// The economy configuration and the shop catalog the app ships, as a test
/// sees them (D-176, ESTRATEGIA-PRUEBAS §5.1): what `AssetEconomyConfig`
/// and `AssetShopCatalog` read from the app's assets.
///
/// A test only says what happens: `given…` replaces the shipped files when
/// the test needs a broken one; a single `when…` reads both files; and
/// `then…` checks what was read, or that reading failed. Without a
/// `given…`, it reads the app's real asset bundle, so the tests check the
/// files that ship (RN-COM-04): the same files the API reads.
final class EconomyFilesTestApi {
  AssetBundle? _bundle;
  ShopCatalogMapper _mapper = const ShopCatalogMapper();
  EconomyConfig? _config;
  ShopCatalog? _catalog;
  Object? _error;

  /// The economy configuration that ships says [json] instead.
  EconomyFilesTestApi givenTheEconomyFile(String json) =>
      _givenFile(AssetEconomyConfig.asset, json);

  /// The shop catalog that ships says [json] instead.
  EconomyFilesTestApi givenTheCatalogFile(String json) =>
      _givenFile(AssetShopCatalog.asset, json);

  /// The app has only the themes [themes] and the avatars [avatars]
  /// (RN-TND-04).
  EconomyFilesTestApi givenTheAppHas({
    Set<String>? themes,
    Set<String>? avatars,
  }) {
    _mapper = ShopCatalogMapper(themes: themes, avatars: avatars);
    return this;
  }

  EconomyFilesTestApi _givenFile(String asset, String json) {
    _bundle = FakeAssetBundle({
      AssetEconomyConfig.asset: _validEconomy,
      AssetShopCatalog.asset: _validCatalog,
      asset: json,
    });
    return this;
  }

  /// The app reads its economy configuration and its shop catalog.
  Future<void> whenTheFilesAreRead() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final bundle = _bundle ?? rootBundle;
    try {
      _config = await AssetEconomyConfig(bundle).read();
      _catalog = await AssetShopCatalog(bundle, _mapper).read();
    } on FormatException catch (error) {
      _error = error;
    }
  }

  /// Reading failed: a shipped file is broken, a broken build that
  /// `ExceptionAspect` reports.
  void thenReadingFails() {
    expect(_error, isFormatException);
  }

  /// A profile with [progress] in the games, whose levels are [levels],
  /// earned [earned] jars, and the achievements gave it [gifts]
  /// (RN-ECO-10 to 14).
  void thenTheProfileEarns(
    Map<GameKey, VariantProgress> progress, {
    required List<LevelDefinition> levels,
    required int earned,
    Map<String, int> gifts = const {},
  }) {
    expect(
      RewardPolicy.of(progress, levels: levels, config: _economy),
      Earnings(earned, gifts),
    );
  }

  /// At most [limit] powers can be used in a game (RN-POD-10).
  void thenThePowersPerGameAre(int limit) {
    expect(_economy.powersPerGame, limit);
  }

  /// Using [power] without inventory costs [price] jars (RN-POD-11).
  void thenThePriceOfThePowerIs(String power, int price) {
    expect(_shop.priceOfPower(power), price);
  }

  /// The item [id] costs [price] jars and adds [units] to [key] in the
  /// inventory (RN-TND-02, RN-ECO-21).
  void thenTheItemIs(
    String id, {
    required int price,
    required String key,
    int units = 1,
  }) {
    final item = _shop.byId(id) ?? fail('no item $id in the catalog');
    expect((item.price, item.inventoryKey, item.units), (price, key, units));
  }

  /// Every power of the catalog has its drawing (RN-POD-42).
  Future<void> thenEveryPowerHasItsIcon() async {
    final powers = [
      for (final item in _shop.items)
        if (item.kind == ShopItemKind.power) item.id,
    ];
    expect(powers, hasLength(12));
    for (final power in powers) {
      final drawing = await rootBundle.loadString('assets/powers/$power.svg');
      expect(drawing, startsWith('<svg'), reason: power);
    }
  }

  /// Every item has its name in Spanish and in English (RN-TND-04).
  void thenEveryItemHasItsNames() {
    for (final item in _shop.items) {
      expect(item.name.keys.toSet(), {'es', 'en'}, reason: item.id);
    }
  }

  EconomyConfig get _economy =>
      _config ?? (throw StateError('the economy was not read'));

  ShopCatalog get _shop =>
      _catalog ?? (throw StateError('the catalog was not read'));

  static const _validEconomy =
      '{"startingGift": 50, "powersPerGame": 3, "rewards": {}, '
      '"achievements": []}';

  static const _validCatalog = '{"items": []}';
}
