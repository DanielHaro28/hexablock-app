import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/presentation/boot/boot_cubit.dart';
import 'package:hexablock_app/frameworks/ui/components/abi_sip_timeline.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_abi_sip.dart';
import 'package:hexablock_app/frameworks/ui/screens/boot/boot_app.dart';
import 'package:hexablock_app/frameworks/ui/screens/boot/boot_keys.dart';
import 'package:material_ui/material_ui.dart';

/// The start of the app as the player sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): the loading screen, the read error and the first screen, which
/// here is only a text.
///
/// `given…` says how each read of the device goes, `when…` starts the app,
/// lets time pass or taps a button, and `then…` checks what is on the
/// display. The time is the fake one of the widget tester.
final class BootAppDriver {
  /// A driver of the start of the app on the screen of [_tester].
  BootAppDriver(this._tester);

  final WidgetTester _tester;

  static const _homeKey = ValueKey<String>('first-screen-under-test');

  final _reads = <Future<String> Function(BootReport report)>[];
  final _discarded = <String>[];
  final _ready = <String>[];
  Completer<String>? _pending;
  bool _withoutSavingFails = false;
  bool _wentOn = false;
  int _tries = 0;

  /// The next read ends well after [after], in the language [language].
  BootAppDriver givenAReadThatEndsAfter(
    Duration after, {
    AppLanguage? language,
  }) {
    _reads.add((report) async {
      report(0.5, language);
      await Future<void>.delayed(after);
      return 'data';
    });
    return this;
  }

  /// The next read fails, in the language [language].
  BootAppDriver givenAReadThatFails({AppLanguage? language}) {
    _reads.add((report) async {
      report(0.5, language);
      throw const PersistenceException();
    });
    return this;
  }

  /// The next read ends only when [whenTheSlowReadEnds] says so.
  BootAppDriver givenAReadThatDoesNotEnd() {
    _reads.add((report) => (_pending = Completer<String>()).future);
    return this;
  }

  /// The next read reports its next step only when [whenTheSlowReadEnds]
  /// says so, and goes on after it.
  BootAppDriver givenAReadWithAnotherStepThatDoesNotEnd() {
    _reads.add((report) async {
      await (_pending = Completer<String>()).future;
      report(0.9);
      _wentOn = true;
      return 'late data';
    });
    return this;
  }

  /// Opening without saving fails too.
  BootAppDriver givenOpeningWithoutSavingFails() {
    _withoutSavingFails = true;
    return this;
  }

  /// The device is set to the language [code].
  BootAppDriver givenTheDeviceLanguageIs(String code) {
    _tester.platformDispatcher.localesTestValue = [Locale(code)];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    return this;
  }

  /// The player asked the device to reduce motion.
  BootAppDriver givenTheDeviceReducesMotion() {
    _tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(_tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    return this;
  }

  /// The app starts.
  Future<void> whenTheAppStarts() async {
    _tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    final cubit = BootCubit<String>(
      (report) => _reads[_tries++](report),
      withoutSaving: (report) async {
        if (_withoutSavingFails) throw const PersistenceException();
        return 'memory';
      },
      discard: _discarded.add,
      onReady: _ready.add,
    );
    addTearDown(cubit.close);
    unawaited(cubit.start());
    await _tester.pumpWidget(
      BootApp<String>(
        cubit: cubit,
        version: '1.0.0',
        ready: (context, data) =>
            const MaterialApp(home: Text('Hexa', key: _homeKey)),
      ),
    );
    _firstNameTop = _nameTop();
  }

  /// [time] passes.
  Future<void> whenTimePasses(Duration time) async {
    await _tester.pump(time);
    await _tester.pump();
  }

  /// The player taps «Reintentar».
  Future<void> whenThePlayerTapsRetry() async {
    await _tester.tap(find.byKey(BootKeys.retry));
    await _tester.pump();
  }

  /// The player taps «Jugar sin guardar».
  Future<void> whenThePlayerTapsPlayWithoutSaving() async {
    await _tester.tap(find.byKey(BootKeys.playWithoutSaving));
    await _tester.pump();
  }

  /// Lets a read that never ends run out of time, so no timer is left when
  /// the test ends.
  Future<void> letTheReadTimeOut() => _tester.pump(const Duration(seconds: 5));

  /// The read that did not end answers now.
  Future<void> whenTheSlowReadEnds() async {
    _pending!.complete('late data');
    await _tester.pump();
  }

  /// The loading screen is on the display.
  void thenTheLoadingScreenIsShown() {
    expect(find.byKey(BootKeys.progress), findsOneWidget);
    expect(find.byKey(BootKeys.error), findsNothing);
    expect(find.byKey(_homeKey), findsNothing);
  }

  /// Abi's cup is tilted: she is taking a sip.
  void thenAbiIsSipping() {
    expect(_abi(AbiSipPart.cup).degrees, lessThan(-5));
  }

  /// Abi does not move and has no steam.
  void thenAbiIsStillWithoutSteam() {
    expect(_abi(AbiSipPart.cup), const AbiSipPose());
    expect(_abi(AbiSipPart.steamLeft).opacity, 0);
    expect(_abi(AbiSipPart.spark).opacity, 0);
  }

  /// Abi does not move and her steam can be seen.
  void thenAbiIsStillWithSteam() {
    expect(_abi(AbiSipPart.cup), const AbiSipPose());
    expect(_abi(AbiSipPart.steamLeft).opacity, 1);
  }

  /// A screen reader calls Abi [label].
  void thenAbiIsCalled(String label) {
    expect(find.bySemanticsLabel(label), findsOneWidget);
  }

  /// The loading screen is fading out over the first screen.
  void thenTheLoadingScreenIsFadingOut() {
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(find.byKey(BootKeys.progress), findsOneWidget);
  }

  /// Only the first screen is left.
  void thenTheLoadingScreenIsGone() {
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(find.byKey(BootKeys.progress), findsNothing);
  }

  /// The name of the suite has not moved since the app started.
  void thenTheNameDidNotMove() {
    expect(_nameTop(), _firstNameTop);
  }

  /// The name of the suite slid up since the app started.
  void thenTheNameSlidUp() {
    expect(_nameTop(), lessThan(_firstNameTop!));
  }

  double? _firstNameTop;

  double _nameTop() => _tester.getTopLeft(find.text('Honeycomb Buzzle')).dy;

  AbiSipPose _abi(AbiSipPart part) =>
      _tester.widget<AbiSipLayer>(find.byKey(AbiSipLayer.keyOf(part))).pose;

  /// The status line of the loading screen says [text].
  void thenTheStatusSays(String text) {
    expect(find.text(text), findsOneWidget);
  }

  /// The read error is on the display, with [texts].
  void thenTheReadErrorIsShown([List<String> texts = const []]) {
    expect(find.byKey(BootKeys.error), findsOneWidget);
    expect(find.byKey(BootKeys.retry), findsOneWidget);
    expect(find.byKey(_homeKey), findsNothing);
    for (final text in texts) {
      expect(find.text(text), findsOneWidget);
    }
  }

  /// The first screen is on the display.
  void thenTheFirstScreenIsShown() {
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(find.byKey(BootKeys.error), findsNothing);
  }

  /// The app opened with what [data] stands for.
  void thenTheAppOpenedWith(String data) {
    expect(_ready, [data]);
  }

  /// The abandoned read stopped before its next step.
  void thenTheSlowReadStopped() {
    expect(_wentOn, isFalse);
  }

  /// The app tried to read [times] times.
  void thenTheDeviceWasRead({required int times}) {
    expect(_tries, times);
  }

  /// What the late read gave was dropped and never used.
  void thenTheLateDataIsDiscarded() {
    expect(_discarded, ['late data']);
    expect(_ready, isNot(contains('late data')));
  }

  /// The app was told that it is ready [times] times.
  void thenTheAppIsReady({required int times}) {
    expect(_ready, hasLength(times));
  }

  /// Nothing overflows the screen.
  void thenNothingOverflows() {
    expect(_tester.takeException(), isNull);
  }
}
