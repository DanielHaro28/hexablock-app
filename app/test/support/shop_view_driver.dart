import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/shop/shop_state.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/screens/shop/shop_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/shop/shop_screen.dart';
import 'package:material_ui/material_ui.dart';

/// The shop view in a given state, as the player sees and touches it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1; TND-01): the screen without its presenter, so
/// each state can be shown on its own.
///
/// `given…` sets the language and what the shop says, `when…` shows the view
/// or touches it, and `then…` checks what the screen shows or what it asked
/// to do. The items are the ones of [ShopMother].
final class ShopViewDriver {
  /// A driver of the shop view on the screen of [_tester].
  ShopViewDriver(this._tester);

  final WidgetTester _tester;

  Locale _locale = const Locale('es');
  ShopState _state = const ShopLoading();
  bool _canSpend = true;
  final _inUse = <String>{};
  bool _useFailed = false;
  final _actions = <String>[];
  bool _shown = false;
  ShopCategory? _category;

  /// The device is set to the language [code].
  ShopViewDriver givenTheDeviceLanguageIs(String code) {
    _locale = Locale(code);
    return this;
  }

  /// The profile has [balance] jars and [units] of what it adds to in the
  /// inventory; [rejected] says why its last purchase was not made.
  ShopViewDriver givenTheShopShows({
    required int balance,
    Map<String, int> units = const {},
    ShopRejection? rejected,
  }) {
    _state = ShopReady(
      [
        for (final item in ShopMother.catalog().items)
          ShopEntry(
            item,
            units[item.inventoryKey] ?? 0,
            affordable: balance >= item.price,
          ),
      ],
      balance,
      rejected: rejected,
    );
    return this;
  }

  /// The shop could not be read (RNF-35).
  ShopViewDriver givenTheShopCannotBeRead() {
    _state = const ShopUnavailable();
    return this;
  }

  /// The game is played without saving, so nothing can be spent
  /// (RN-ECO-37).
  ShopViewDriver givenThePlayerPlaysWithoutSaving() {
    _canSpend = false;
    return this;
  }

  /// The player uses the theme or the avatar [id] (RN-TND-20, 21).
  ShopViewDriver givenTheItemInUseIs(String id) {
    _inUse.add(id);
    return this;
  }

  /// The last «Use» could not be kept (D-39).
  ShopViewDriver givenTheChoiceCouldNotBeKept() {
    _useFailed = true;
    return this;
  }

  /// The player is looking at the [category] of the shop (D-286).
  ShopViewDriver givenThePlayerLooksAt(ShopCategory category) {
    _category = category;
    return this;
  }

  /// The player taps the button of the [category] (D-286).
  Future<void> whenThePlayerChooses(ShopCategory category) async {
    await _show();
    await _tapCategory(category);
  }

  /// The shop says it again, with [units] now in the inventory.
  Future<void> whenTheShopChanges({
    required int balance,
    required Map<String, int> units,
  }) async {
    await _show();
    givenTheShopShows(balance: balance, units: units);
    await _pump();
  }

  /// The view is on the display.
  Future<void> whenItIsShown() => _show();

  /// The player taps the button of the item [id].
  Future<void> whenThePlayerTapsTheButtonOf(String id) async {
    await _show();
    await _tester.ensureVisible(find.byKey(ShopKeys.action(id)));
    await _tester.tap(find.byKey(ShopKeys.action(id)));
    await _tester.pumpAndSettle();
  }

  /// The player taps «Try again».
  Future<void> whenThePlayerTapsTryAgain() async {
    await _show();
    await _tester.tap(find.byKey(ShopKeys.retry));
    await _tester.pumpAndSettle();
  }

  /// The shop lists the items [ids], in this order (RN-TND-02).
  void thenItListsTheItems(List<String> ids) {
    final listed = _tester
        .widgetList(find.byWidgetPredicate((w) => _isItem(w.key)))
        .map((w) => (w.key! as ValueKey<String>).value.substring(10))
        .toList();
    expect(listed, ids);
  }

  /// The row of the item [id] shows the drawing [asset] beside its name, or
  /// none when it is `null` (D-291).
  void thenTheThumbnailOfIs(String id, String? asset) {
    final drawing = find.descendant(
      of: find.byKey(ShopKeys.item(id)),
      matching: find.byKey(ShopKeys.thumbnail(id)),
    );
    if (asset == null) {
      expect(drawing, findsNothing);
      return;
    }
    final picture = _tester.widget<SvgPicture>(
      find.descendant(of: drawing, matching: find.byType(SvgPicture)),
    );
    expect((picture.bytesLoader as SvgAssetLoader).assetName, asset);
  }

  /// The button of the item [id] says [text] and can be tapped.
  void thenTheButtonOfSays(String id, String text) {
    final button = find.byKey(ShopKeys.action(id));
    expect(
      find.descendant(of: button, matching: find.text(text)),
      findsOneWidget,
    );
  }

  /// The button of the item [id] cannot be tapped.
  void thenTheButtonOfIsDisabled(String id) {
    expect(
      _tester.getSemantics(find.byKey(ShopKeys.action(id))),
      isSemantics(hasEnabledState: true, isEnabled: false),
    );
  }

  /// The button of the item [id] can be tapped.
  void thenTheButtonOfIsEnabled(String id) {
    expect(
      _tester.getSemantics(find.byKey(ShopKeys.action(id))),
      isSemantics(hasEnabledState: true, isEnabled: true),
    );
  }

  /// The item [id] shows its price as [price].
  void thenThePriceOfIs(String id, String price) {
    expect(
      find.descendant(
        of: find.byKey(ShopKeys.item(id)),
        matching: find.text(price),
      ),
      findsOneWidget,
    );
  }

  /// The jar counter shows [number].
  void thenTheJarCounterShows(String number) {
    expect(
      find.descendant(
        of: find.byKey(ShopKeys.jarCounter),
        matching: find.text(number),
      ),
      findsOneWidget,
    );
  }

  /// The screen says [text] in its notice.
  void thenTheNoticeSays(String text) {
    expect(
      find.descendant(
        of: find.byKey(ShopKeys.notice),
        matching: find.text(text),
      ),
      findsOneWidget,
    );
  }

  /// The screen has no notice.
  void thenThereIsNoNotice() {
    expect(find.byKey(ShopKeys.notice), findsNothing);
  }

  /// The screen says [text] where the items would be.
  void thenTheScreenSays(String text) {
    expect(find.text(text), findsOneWidget);
  }

  /// The view asked to do exactly [actions], in order.
  void thenItAsked(List<String> actions) {
    expect(_actions, actions);
  }

  bool _isItem(Key? key) =>
      key is ValueKey<String> && key.value.startsWith('shop-item-');

  Future<void> _show() async {
    if (_shown) return;
    _shown = true;
    _tester.view
      ..physicalSize = const Size(390, 1600)
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    await _pump();
    if (_category case final category?) await _tapCategory(category);
  }

  Future<void> _tapCategory(ShopCategory category) async {
    await _tester.tap(find.byKey(ComponentKeys.chip(category)));
    await _tester.pumpAndSettle();
  }

  Future<void> _pump() async {
    await _tester.pumpWidget(
      MaterialApp(
        theme: HexaTheme.crema(),
        locale: _locale,
        localizationsDelegates: HexaBlockApp.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ShopView(
          state: _state,
          canSpend: _canSpend,
          onBuy: (id) => _actions.add('buy $id'),
          inUse: _inUse,
          useFailed: _useFailed,
          onUse: (item) => _actions.add('use ${item.id}'),
          onBack: () => _actions.add('back'),
          onRetry: () => _actions.add('retry'),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }
}
