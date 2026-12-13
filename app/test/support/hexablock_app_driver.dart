import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/app_sizes.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/theme/hexa_radii.dart';
import 'package:hexablock_app/frameworks/theme/hexa_shadows.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:material_ui/material_ui.dart';

import 'mouse_gestures.dart';

/// The root of the app as a screen sees it (D-176, ESTRATEGIA-PRUEBAS §5.1):
/// `HexaBlockApp` showing a first screen that is only a text.
///
/// `given…` sets the language of the device, `whenTheAppStarts` shows the app
/// and `then…` checks what that screen receives from it.
final class HexaBlockAppDriver {
  /// A driver of the app on the screen of [_tester].
  HexaBlockAppDriver(this._tester);

  final WidgetTester _tester;

  static const _screenKey = ValueKey<String>('screen-under-test');
  static const _scrollKey = ValueKey<String>('scroll-under-test');
  ScrollController? _scrollController;
  bool _scrollable = false;

  /// The viewport has [size] at 1.0 device pixel ratio.
  HexaBlockAppDriver givenTheViewportIs(Size size) {
    _tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    return this;
  }

  /// The app displays a scrollable list instead of a single text.
  HexaBlockAppDriver givenAScrollableList() {
    _scrollable = true;
    return this;
  }

  /// The device is set to the language [code].
  void givenTheDeviceLanguageIs(String code) {
    _tester.platformDispatcher.localesTestValue = [Locale(code)];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
  }

  /// The app starts on its first screen.
  Future<void> whenTheAppStarts() async {
    if (!_scrollable) {
      await _tester.pumpWidget(
        const HexaBlockApp(home: Text('Hexa', key: _screenKey)),
      );
      return;
    }
    final controller = ScrollController();
    _scrollController = controller;
    addTearDown(controller.dispose);
    await _tester.pumpWidget(
      HexaBlockApp(
        home: ListView.builder(
          key: _scrollKey,
          controller: controller,
          itemCount: 30,
          itemBuilder: (_, index) => SizedBox(
            height: 80,
            child: Text('Item $index', key: index == 0 ? _screenKey : null),
          ),
        ),
      ),
    );
  }

  /// The player drags the scrollable list using a mouse pointer.
  Future<void> whenThePlayerDragsWithMouse() async {
    final center = _tester.getCenter(find.byKey(_scrollKey));
    await _tester.dragWithMouse(center, const Offset(0, -180));
  }

  /// The content rendered on screen has exact width [expectedWidth].
  void thenTheContentWidthIs(double expectedWidth) {
    final width = _tester.getSize(find.byKey(_screenKey)).width;
    expect(width, expectedWidth);
  }

  /// The content rendered on screen matches the desktop shell maximum width.
  void thenTheContentWidthMatchesDesktopShell() =>
      thenTheContentWidthIs(AppSizes.maxAppWidth);

  /// The scrollable list moved down after the mouse drag.
  void thenTheListScrolled() {
    final controller =
        _scrollController ?? fail('givenAScrollableList was not configured');
    expect(controller.offset, greaterThan(0));
  }

  /// The first screen is on the display.
  void thenTheFirstScreenIsShown() {
    expect(find.byKey(_screenKey), findsOneWidget);
  }

  /// The screen reads the design tokens and the theme's background.
  void thenTheScreenHasTheDesignTokens() {
    expect(HexaColors.of(_screen), HexaColors.crema);
    expect(HexaRadii.of(_screen), HexaRadii.standard);
    expect(HexaShadows.of(_screen), HexaShadows.standard);
    expect(Theme.of(_screen).scaffoldBackgroundColor, HexaColors.crema.bg);
  }

  /// The app speaks [code] and the Material texts say [back] for going back.
  void thenTheTextsAreIn(String code, {required String back}) {
    expect(Localizations.localeOf(_screen), Locale(code));
    expect(MaterialLocalizations.of(_screen).backButtonTooltip, back);
  }

  /// Every one of the 15 text roles selects its weight on the variable font.
  void thenEveryTextRoleSetsItsWeight() {
    final theme = Theme.of(_screen).textTheme;
    final roles = [
      theme.displayLarge,
      theme.displayMedium,
      theme.displaySmall,
      theme.headlineLarge,
      theme.headlineMedium,
      theme.headlineSmall,
      theme.titleLarge,
      theme.titleMedium,
      theme.titleSmall,
      theme.bodyLarge,
      theme.bodyMedium,
      theme.bodySmall,
      theme.labelLarge,
      theme.labelMedium,
      theme.labelSmall,
    ];
    expect(
      roles.map((style) => style?.fontVariations ?? const <FontVariation>[]),
      everyElement(isNotEmpty),
    );
  }

  /// The text of the screen is drawn in `ink`, with no underline.
  void thenTheTextIsInkWithoutUnderline() {
    final style = DefaultTextStyle.of(_screen).style;
    expect(style.color, HexaColors.crema.ink);
    expect(style.decoration, isNot(TextDecoration.underline));
  }

  BuildContext get _screen => _tester.element(find.byKey(_screenKey));
}
