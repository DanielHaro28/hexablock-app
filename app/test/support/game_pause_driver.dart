import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';

import 'screen_over_menu.dart';

/// Pausing and leaving a game, as the player does it on the game screen of
/// any variant (D-176, ESTRATEGIA-PRUEBAS §5.1). The screen is opened by the
/// driver of its variant.
final class GamePauseDriver {
  /// A driver over the screen of [_tester].
  GamePauseDriver(this._tester);

  final WidgetTester _tester;

  /// The screen is [size] logical pixels.
  GamePauseDriver givenAScreenOf(Size size) {
    _tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    return this;
  }

  /// Nothing drawn was wider or taller than its place.
  void thenNothingOverflows() {
    expect(_tester.takeException(), isNull);
  }

  /// The player already paused the game.
  Future<GamePauseDriver> givenTheGameIsPaused() async {
    await whenThePlayerPauses();
    return this;
  }

  /// The player already asked to go back to the menu.
  Future<GamePauseDriver> givenThePlayerAskedForTheMenu() async {
    await whenThePlayerPauses();
    await whenThePlayerGoesToTheMenu();
    return this;
  }

  /// The player already tried to leave and was warned.
  Future<GamePauseDriver> givenThePlayerWasWarned() async {
    await whenThePlayerLeaves();
    return this;
  }

  Future<void> whenThePlayerPauses() => _tap(GamePageKeys.pause);

  Future<void> whenThePlayerTapsSound() => _tap(GamePageKeys.pauseSound);

  Future<void> whenThePlayerTapsMusic() => _tap(GamePageKeys.pauseMusic);

  Future<void> whenThePlayerContinues() => _tap(GamePageKeys.resume);

  Future<void> whenThePlayerRestarts() => _tap(GamePageKeys.restart);

  Future<void> whenThePlayerGoesToTheMenu() => _tap(GamePageKeys.backToMenu);

  Future<void> whenThePlayerLeaves() => _tap(GamePageKeys.leave);

  Future<void> whenThePlayerChoosesToKeepPlaying() => _tap(GamePageKeys.stay);

  /// The player taps the dimmed screen above the sheet.
  Future<void> whenThePlayerTapsOutsideTheSheet() async {
    await _tester.tapAt(const Offset(8, 8));
    await _tester.pumpAndSettle();
  }

  /// The player uses the Back button of Android.
  Future<void> whenThePlayerPressesBack() async {
    await _tester.binding.handlePopRoute();
    await _tester.pumpAndSettle();
  }

  /// Another app comes to the front, and later the player returns.
  Future<void> whenTheAppGoesToTheBackground() async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      _tester.binding.handleAppLifecycleStateChanged(state);
    }
    await _tester.pumpAndSettle();
  }

  void thenThePauseSheetIsShown() {
    expect(find.byKey(GamePageKeys.pauseSheet), findsOneWidget);
  }

  void thenNoSheetIsShown() {
    expect(find.byKey(GamePageKeys.pauseSheet), findsNothing);
    expect(find.byKey(GamePageKeys.leaveSheet), findsNothing);
  }

  void thenItAsksToLeave() {
    expect(find.byKey(GamePageKeys.leaveSheet), findsOneWidget);
  }

  void thenThePlayerIsAtTheMenu() {
    expect(find.byKey(menuKey), findsOneWidget);
    expect(find.byKey(GamePageKeys.board), findsNothing);
  }

  void thenThePlayerIsStillInTheGame() {
    expect(find.byKey(GamePageKeys.board), findsOneWidget);
  }

  void thenThereIsNoPauseButton() {
    expect(find.byKey(GamePageKeys.pause), findsNothing);
  }

  /// The two sound switches of the sheet are on or off.
  void thenTheSoundSwitchesAre({required bool sound, required bool music}) {
    bool? on(Key key) =>
        _tester.widget<Semantics>(find.byKey(key)).properties.toggled;
    expect(
      (on(GamePageKeys.pauseSound), on(GamePageKeys.pauseMusic)),
      (sound, music),
    );
  }

  void thenThereAreNoSoundSwitches() {
    expect(find.byKey(GamePageKeys.pauseSound), findsNothing);
    expect(find.byKey(GamePageKeys.pauseMusic), findsNothing);
  }

  /// The screen shows each of [texts].
  void thenItShows(List<String> texts) {
    for (final text in texts) {
      expect(find.text(text), findsOneWidget);
    }
  }

  Future<void> _tap(Key key) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.tap(find.byKey(key));
    await _tester.pumpAndSettle();
  }
}
