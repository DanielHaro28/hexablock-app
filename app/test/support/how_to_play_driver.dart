import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/game/how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/game/how_to_play_screen.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';

/// "How to play" (NAV-05) as the player uses it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): from a game or from its pause. The game screen is opened by the
/// driver of its variant.
final class HowToPlayDriver {
  /// A driver over the screen of [_tester].
  HowToPlayDriver(this._tester);

  final WidgetTester _tester;

  /// The player already opened the help from the top bar of the game.
  Future<HowToPlayDriver> givenTheHelpIsOpenFromTheGame() async {
    await whenThePlayerAsksForHelpInTheGame();
    return this;
  }

  /// The player already opened the help from the pause.
  Future<HowToPlayDriver> givenTheHelpIsOpenFromThePause() async {
    await whenThePlayerAsksForHelpInThePause();
    return this;
  }

  /// The player taps «?» in the top bar of the game.
  Future<void> whenThePlayerAsksForHelpInTheGame() => _tap(GamePageKeys.help);

  /// The player taps «?» on the pause sheet.
  Future<void> whenThePlayerAsksForHelpInThePause() =>
      _tap(GamePageKeys.pauseHelp);

  /// The player goes back from the help.
  Future<void> whenThePlayerClosesTheHelp() =>
      _tap(ComponentKeys.topBarLeading);

  /// The help of a game titled [title] opens on its own, in [language].
  Future<void> whenTheHelpOpens(
    HowToPlay howToPlay, {
    required String title,
    required String language,
  }) async {
    _tester.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    await _tester.pumpWidget(
      HexaBlockApp(
        home: HowToPlayScreen(
          gameTitle: (_) => title,
          howToPlay: howToPlay,
          onBack: () {},
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }

  /// The help is on screen and says each of [texts], whole or in part.
  void thenTheHelpSays(List<String> texts) {
    expect(find.byType(HowToPlayScreen), findsOneWidget);
    for (final text in texts) {
      expect(find.textContaining(text), findsOneWidget, reason: text);
    }
  }

  void thenTheHelpIsClosed() {
    expect(find.byType(HowToPlayScreen), findsNothing);
  }

  void thenThereIsNoHelpButton() {
    expect(find.byKey(GamePageKeys.help), findsNothing);
  }

  Future<void> _tap(Key key) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.tap(find.byKey(key));
    await _tester.pumpAndSettle();
  }
}
