import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/home/home_state.dart';
import 'package:hexablock_app/adapters/presentation/wallet/wallet_state.dart';
import 'package:hexablock_app/config/game_catalog.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/theme/avatar_drawings.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/screens/home/home_game.dart';
import 'package:hexablock_app/frameworks/ui/screens/home/home_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/home/home_screen.dart';
import 'package:hexablock_app/frameworks/ui/without_saving.dart';
import 'package:material_ui/material_ui.dart';

import 'home_game_mother.dart';

/// The home view in a given state, as the player sees and touches it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1; NAV-01, DIS-11): the screen without its
/// presenter, so each state of the cards can be shown on its own.
///
/// `given…` sets the language and what the cards say, `when…` shows the
/// view or taps a card, and `then…` checks what the screen shows or what it
/// asked to do. The view shows Hexa Lines first, so a card's footer is read
/// from it.
final class HomeViewDriver {
  /// A driver of the home view on the screen of [_tester].
  HomeViewDriver(this._tester);

  final WidgetTester _tester;

  static const _lines = 'hexa-lines';

  Locale _locale = const Locale('es');
  HomeState _state = const HomeLoading();
  List<HomeGame> _games = gameCatalog;
  WalletState _wallet = const WalletLoading();
  final _actions = <String>[];
  bool _withoutSaving = false;
  ShopItem? _avatar;
  double _width = 390;
  bool _shown = false;

  /// The player chose the avatar [ShopMother.avatar] (RN-TND-21).
  HomeViewDriver givenTheAvatarChosen() {
    _avatar = ShopMother.catalog().items.singleWhere(
      (item) => item.id == ShopMother.avatar,
    );
    return this;
  }

  /// The phone is [width] wide.
  HomeViewDriver givenAPhoneWidth(double width) {
    _width = width;
    return this;
  }

  /// The app opened in without-saving (in-memory) mode.
  HomeViewDriver givenWithoutSaving() {
    _withoutSaving = true;
    return this;
  }

  /// The device is set to the language [code].
  HomeViewDriver givenTheDeviceLanguageIs(String code) {
    _locale = Locale(code);
    return this;
  }

  /// Hexa Lines keeps a record of [score].
  HomeViewDriver givenARecordOf(int score) {
    _state = HomeReady({_lines: HomeRecord(score)});
    return this;
  }

  /// Hexa Lines has a saved game.
  HomeViewDriver givenASavedGame() {
    _state = const HomeReady({_lines: HomeSavedGame()});
    return this;
  }

  /// The active profile has [balance] jars (RN-ECO-40).
  HomeViewDriver givenTheBalanceIs(int balance) {
    _wallet = WalletReady(balance);
    return this;
  }

  /// The wallet could not be read (RNF-35).
  HomeViewDriver givenTheWalletCannotBeRead() {
    _wallet = const WalletUnknown();
    return this;
  }

  /// Hexa Lines cannot be played with the chosen cell shape (RN-TOP-34).
  HomeViewDriver givenTheGameHasNoLevelsForTheShape() {
    _state = const HomeReady({_lines: HomeUnavailableShape()});
    return this;
  }

  /// A fifth game is registered with its card after the four games, and
  /// the cards were read: it was never played (RNF-03, #373).
  HomeViewDriver givenAFifthGame() {
    _games = [...gameCatalog, HomeGameMother.fifth()];
    _state = const HomeReady({});
    return this;
  }

  /// The view is on the display.
  Future<void> whenItIsShown() => _show();

  /// The player taps the card of Hexa Lines.
  Future<void> whenThePlayerTapsTheCard() async {
    await _show();
    await _tester.tap(find.byKey(HomeKeys.card(_lines)));
    await _tester.pumpAndSettle();
  }

  /// The player taps the card of the fifth game.
  Future<void> whenThePlayerTapsTheFifthCard() async {
    await _show();
    final card = find.byKey(HomeKeys.card(HomeGameMother.fifthGameId));
    await _tester.ensureVisible(card);
    await _tester.pumpAndSettle();
    await _tester.tap(card);
    await _tester.pumpAndSettle();
  }

  /// The player taps the shop button of the top bar.
  Future<void> whenThePlayerTapsTheShopButton() async {
    await _show();
    await _tester.tap(find.byKey(ComponentKeys.topBarLeading));
    await _tester.pumpAndSettle();
  }

  /// The player opens the menu of the card and closes it by tapping the
  /// card itself.
  Future<void> whenThePlayerClosesTheMenuByTappingTheCard() async {
    await _show();
    final card = find.byKey(HomeKeys.card(_lines));
    await _tester.tap(
      find.descendant(of: card, matching: find.byKey(ComponentKeys.menuButton)),
    );
    await _tester.pumpAndSettle();
    await _tester.tapAt(_tester.getBottomRight(card) - const Offset(12, 12));
    await _tester.pumpAndSettle();
  }

  /// The player opens the menu of the card and chooses «New game».
  Future<void> whenThePlayerChoosesANewGame() async {
    await _show();
    final card = find.byKey(HomeKeys.card(_lines));
    Finder inCard(Key key) =>
        find.descendant(of: card, matching: find.byKey(key));
    await _tester.tap(inCard(ComponentKeys.menuButton));
    await _tester.pumpAndSettle();
    await _tester.tap(find.byKey(ComponentKeys.menuItem(0)));
    await _tester.pumpAndSettle();
  }

  /// The footer of Hexa Lines says [text].
  void thenTheFooterSays(String text) {
    final footer = find.descendant(
      of: find.byKey(HomeKeys.card(_lines)),
      matching: find.byKey(ComponentKeys.cardFooter),
    );
    expect(
      find.descendant(of: footer, matching: find.text(text)),
      findsOneWidget,
    );
  }

  /// The jar counter shows [number] and a screen reader says [spoken].
  void thenTheJarCounterShows(String number, {required String spoken}) {
    final counter = find.byKey(HomeKeys.jarCounter);
    expect(
      find.descendant(of: counter, matching: find.text(number)),
      findsOneWidget,
    );
    expect(_tester.getSemantics(counter), matchesSemantics(label: spoken));
  }

  /// The jar counter shows [number] and a screen reader says [spoken] as
  /// soon as it changes, since it explains why honey cannot be spent
  /// (RN-ECO-41).
  void thenTheJarCounterExplains(String number, {required String spoken}) {
    final counter = find.byKey(HomeKeys.jarCounter);
    expect(
      find.descendant(of: counter, matching: find.text(number)),
      findsOneWidget,
    );
    expect(
      _tester.getSemantics(counter),
      matchesSemantics(label: spoken, isLiveRegion: true),
    );
  }

  /// A screen reader does not hear the notice of the negative balance on
  /// its own: the counter already says it (RN-ECO-41).
  void thenTheNegativeBalanceNoticeIsNotHeardTwice() {
    final notice = find.byKey(HomeKeys.negativeBalance);
    expect(notice, findsOneWidget);
    final text = find.descendant(of: notice, matching: find.byType(Text));
    final written = _tester.widget<Text>(text.first).data!;
    expect(find.bySemanticsLabel(written), findsNothing);
  }

  /// The chosen avatar is drawn to the left of the suite's name, in the
  /// place of Abi (D-296).
  void thenTheChosenAvatarIsBesideTheName() {
    final avatar = find.byKey(HomeKeys.avatar);
    expect(
      (_tester.widget<SvgPicture>(avatar).bytesLoader as SvgAssetLoader)
          .assetName,
      avatarAssets[_avatar!.look],
    );
    expect(find.byKey(ComponentKeys.abi), findsNothing);
    _expectLeftOfTheName(avatar);
  }

  /// With no avatar chosen, Abi is beside the suite's name (D-296).
  void thenAbiIsBesideTheName() {
    expect(find.byKey(HomeKeys.avatar), findsNothing);
    _expectLeftOfTheName(find.byKey(ComponentKeys.abi));
  }

  void _expectLeftOfTheName(Finder picture) {
    final drawing = _tester.getRect(picture);
    final name = _tester.getRect(find.byKey(HomeKeys.title));
    expect(drawing.right, lessThanOrEqualTo(name.left));
    expect(drawing.top < name.bottom && name.top < drawing.bottom, isTrue);
  }

  /// Each word of the suite's name is written on a single line.
  void thenNoWordOfTheNameIsSplit() {
    final paragraph = _tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(HomeKeys.title),
        matching: find.byType(RichText),
      ),
    );
    final name = paragraph.text.toPlainText();
    var start = 0;
    for (final word in name.split(' ')) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + word.length),
      );
      expect({for (final box in boxes) box.top}, hasLength(1), reason: word);
      start += word.length + 1;
    }
  }

  /// There is no jar counter.
  void thenThereIsNoJarCounter() {
    expect(find.byKey(HomeKeys.jarCounter), findsNothing);
  }

  /// The screen says [text] about the negative balance (RN-ECO-41), or
  /// says nothing about it if [text] is `null`.
  void thenTheNegativeBalanceNoticeSays(String? text) {
    final notice = find.byKey(HomeKeys.negativeBalance);
    expect(
      text == null
          ? notice
          : find.descendant(of: notice, matching: find.text(text)),
      text == null ? findsNothing : findsOneWidget,
    );
  }

  /// The view asked to do exactly [actions], in order.
  void thenItAsked(List<String> actions) {
    expect(_actions, actions);
  }

  /// The home screen shows a visible notice that progress is not being saved.
  void thenTheWithoutSavingNoticeIsShown() {
    final banner = find.byKey(HomeKeys.withoutSavingNotice);
    expect(banner, findsOneWidget);
    final element = _tester.element(banner);
    final expected = AppLocalizations.of(element).loadErrorNotSaved;
    expect(
      find.descendant(of: banner, matching: find.text(expected)),
      findsOneWidget,
    );
  }

  /// The home screen hides the without-saving notice when saving is active.
  void thenTheWithoutSavingNoticeIsHidden() {
    expect(find.byKey(HomeKeys.withoutSavingNotice), findsNothing);
  }

  Future<void> _show() async {
    if (_shown) return;
    _shown = true;
    _tester.view
      ..physicalSize = Size(_width, 844)
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    await _tester.pumpWidget(
      MaterialApp(
        theme: HexaTheme.crema(),
        locale: _locale,
        localizationsDelegates: HexaBlockApp.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: WithoutSaving(
          active: _withoutSaving,
          child: HomeView(
            games: _games,
            state: _state,
            wallet: _wallet,
            avatar: _avatar,
            onSettings: () {},
            onLeaderboard: () {},
            onShop: () => _actions.add('shop'),
            onPlay: (HomeGame game) => _actions.add('new ${game.gameId}'),
            onContinue: (HomeGame game) =>
                _actions.add('continue ${game.gameId}'),
          ),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }
}
