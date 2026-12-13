import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/adapters/presentation/settings/active_cell_shape.dart';
import 'package:hexablock_app/adapters/presentation/wallet/wallet_cubit.dart';
import 'package:hexablock_app/config/game_catalog.dart';
import 'package:hexablock_app/config/game_catalog_check.dart';
import 'package:hexablock_app/config/game_launcher.dart';
import 'package:hexablock_app/config/hexa_fit_module.dart';
import 'package:hexablock_app/config/hexa_lines_module.dart';
import 'package:hexablock_app/config/hexa_merge_module.dart';
import 'package:hexablock_app/config/hexa_sort_module.dart';
import 'package:hexablock_app/config/registries.dart';
import 'package:hexablock_app/config/topology_entry.dart';
import 'package:hexablock_app/config/variant_module.dart';
import 'package:hexablock_app/frameworks/ui/screens/home/home_game.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';

import 'fake_variant_module.dart';
import 'home_game_mother.dart';
import 'lines_config_json_mother.dart';

/// The home cards and the registered variants as `registerDependencies`
/// checks them (D-176, #373).
///
/// It starts as the app: the cards of `gameCatalog` and, for each, a module
/// of the same kind (Hexa Fit and Hexa Sort played by levels), registered
/// as `registerDependencies` registers them. The `given…` add a fifth game
/// or break the agreement in one way; a fifth game opens through the real
/// `openGame`, with the registries `registerDependencies` gives it.
final class GameCatalogTestApi {
  /// The app's cards and modules.
  GameCatalogTestApi() {
    _register(const FakeVariantModule(HexaLinesModule.id));
    _register(const FakeLevelVariantModule(HexaFitModule.id, 'fit'));
    _register(const FakeLevelVariantModule(HexaSortModule.id, 'sort'));
    _register(const FakeVariantModule(HexaMergeModule.id));
  }

  /// The `gameId` of the fifth game, which the app does not have.
  static const _fifth = HomeGameMother.fifthGameId;

  final List<HomeGame> _cards = [...gameCatalog];
  final _variants = VariantRegistry();
  final _families = LevelFamilyRegistry();
  final _validators = LevelValidatorRegistry();
  final _bestAttempts = ProgressModelRegistry();
  Object? _error;

  /// A fifth game, played by levels if [byLevels], with its card and its
  /// module registered as any other: nothing else of the app changes.
  GameCatalogTestApi givenAFifthGame({bool byLevels = false}) {
    _cards.add(HomeGameMother.fifth(byLevels: byLevels));
    _register(
      byLevels
          ? const FakeLevelVariantModule(_fifth, 'fill')
          : const FakeVariantModule(_fifth),
    );
    return this;
  }

  /// The card of the fifth game, whose module was never registered.
  GameCatalogTestApi givenACardWithoutItsModule() {
    _cards.add(HomeGameMother.fifth());
    return this;
  }

  /// The module of the fifth game, registered without its card.
  GameCatalogTestApi givenAModuleWithoutItsCard() {
    _register(const FakeVariantModule(_fifth));
    return this;
  }

  /// The card of Hexa Lines, twice.
  GameCatalogTestApi givenTheSameCardTwice() {
    _cards.add(_cards.first);
    return this;
  }

  /// A card played by levels whose module is not a `LevelVariantModule`.
  GameCatalogTestApi givenACardByLevelsWithoutALevelModule() {
    _cards.add(HomeGameMother.fifth(byLevels: true));
    _register(const FakeVariantModule(_fifth));
    return this;
  }

  /// A module played by levels whose card says it is not.
  GameCatalogTestApi givenALevelModuleWhoseCardIsNotByLevels() {
    _cards.add(HomeGameMother.fifth());
    _register(const FakeLevelVariantModule(_fifth, 'fill'));
    return this;
  }

  /// A game played by levels whose validator was never registered.
  GameCatalogTestApi givenAGameByLevelsWithoutItsValidator() {
    _cards.add(HomeGameMother.fifth(byLevels: true));
    _register(
      const FakeLevelVariantModule(_fifth, 'fill'),
      withValidator: false,
    );
    return this;
  }

  /// The cards and the variants are checked, as at startup.
  void whenTheCatalogIsChecked() {
    _families.seal();
    try {
      checkGameCatalog(
        _cards,
        variants: _variants,
        families: _families,
        validators: _validators,
        bestAttempts: _bestAttempts,
      );
    } on StateError catch (error) {
      _error = error;
    }
  }

  /// The card of the fifth game is tapped: `openGame` opens the module
  /// registered for it, on hexagons, the shape of a player who never chose
  /// one, and [tester] shows it.
  Future<void> whenTheFifthGameIsOpened(WidgetTester tester) async {
    final wallet = WalletCubit(const _EmptyWallet());
    addTearDown(wallet.close);
    final getIt = GetIt.asNewInstance()
      ..registerSingleton(_variants)
      ..registerSingleton(
        TopologyRegistry()..add(
          const TopologyEntry(
            HexTopology(),
            HexLayout(),
            LinesConfigJsonMother.hexCell,
            _hexCellJson,
          ),
        ),
      )
      ..registerSingleton(
        ActiveCellShape(
          const _NeverChosen(),
          available: () => const [defaultTopology],
          fallback: defaultTopology,
        ),
      )
      ..registerSingleton<SeedSource>(() => 1)
      ..registerSingleton(wallet);
    await tester.pumpWidget(openGame(getIt, _fifth));
  }

  /// The cards and the variants agree.
  void thenTheCatalogIsAccepted() {
    expect(_error, isNull);
  }

  /// The check stops the app and says [what].
  void thenTheCatalogIsRefusedBecause(String what) {
    expect(
      _error,
      isA<StateError>().having(
        (error) => error.message,
        'message',
        contains(what),
      ),
    );
  }

  /// The screen of the fifth game's module opened.
  void thenTheFifthGameOpened() {
    expect(find.byKey(const ValueKey(_fifth)), findsOneWidget);
  }

  void _register(VariantModule module, {bool withValidator = true}) {
    _variants.add(module);
    if (module case final LevelVariantModule levelModule) {
      _families.add(levelModule.gameId, levelModule.levelFamily);
      if (withValidator) {
        _validators.add(levelModule.gameId, levelModule.levelValidator);
      }
      _bestAttempts.add(levelModule.gameId, levelModule.bestAttempt);
    }
  }

  static List<int> _hexCellJson(HexCoord cell) => [cell.q, cell.r];
}

/// The wallet of a player who has no honey: the fifth game only needs the
/// jar counter to exist (RN-ECO-40).
final class _EmptyWallet implements ICommandService<(), Wallet> {
  const _EmptyWallet();

  @override
  Future<Either<AppFailure, Wallet>> execute(() command) async => Right(
    Wallet.of(
      earnings: Earnings(0, const {}),
      entries: const [],
      catalog: ShopCatalog([]),
    ),
  );
}

/// The cell shape of a player who never chose one (RN-TOP-30).
final class _NeverChosen implements ICommandService<(), CellShapeChoice> {
  const _NeverChosen();

  @override
  Future<Either<AppFailure, CellShapeChoice>> execute(() command) async =>
      const Right(CellShapeChoice(null, locked: false));
}
