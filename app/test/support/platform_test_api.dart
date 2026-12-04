import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/metrics/log_metrics.dart';
import 'package:hexablock_app/frameworks/platform/error_handlers.dart';
import 'package:hexablock_app/frameworks/platform/platform_logger.dart';
import 'package:hexablock_app/frameworks/platform/system_clock.dart';
import 'package:hexablock_app/frameworks/platform/system_delay.dart';

/// The platform of the app as a test sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): the errors outside a use case, the console log, the metrics in the
/// log, the clock of the device and its wait between two attempts (D-162,
/// D-163, RN-COM-52, SEC-MOB-05, SEC-WEB-06).
///
/// A test only says what happens: `given…` sets the build up and what the
/// app already logged, and returns this API so the calls chain; a single
/// `when…` reports an error, logs, measures a run, reads the clock or
/// waits; and `then…` checks what is visible: the lines of the console,
/// what was logged, whether the error was handled, what the clock read and
/// which timers the wait started. The wait runs in a zone that records its
/// timers and fires them at once, so no test waits for real time. This
/// class builds the logger, the metrics, the clock and the wait, installs
/// the error handlers over a [FakeLogger] and puts back the handlers of
/// Flutter and of the platform before the `when…` returns, so no test
/// touches that global
/// state and a constructor that changes is fixed here and in no test
/// (Martin, cap. 28, p. 252).
///
/// The build is a development one unless [givenAReleaseBuild] says
/// otherwise.
final class PlatformTestApi {
  final _logged = FakeLogger();
  final _lines = <String>[];

  bool _verbose = true;
  final _alreadyLogged = <LogEntry>[];

  bool _acted = false;
  Object? _reported;
  StackTrace? _reportedStack;
  int _previousHandlerCalls = 0;
  bool? _handled;
  (int, int)? _readings;
  DateTime? _date;
  final _timers = <Duration>[];

  /// The app is a release build: it is not verbose (SEC-MOB-05).
  PlatformTestApi givenAReleaseBuild() {
    _beforeTheWhen('givenAReleaseBuild');
    if (_alreadyLogged.isNotEmpty) {
      throw StateError('givenAReleaseBuild: it goes before what was logged');
    }
    _verbose = false;
    return this;
  }

  /// The app already logged [entry] on the console.
  PlatformTestApi givenTheAppLogged(LogEntry entry) {
    _beforeTheWhen('givenTheAppLogged');
    _alreadyLogged.add(entry);
    return this;
  }

  /// Flutter reports an error of the rendering library, a [StateError],
  /// while it builds or paints a widget.
  Future<void> whenAFlutterErrorIsReported() =>
      _withTheErrorHandlers('whenAFlutterErrorIsReported', () {
        final error = _reported = StateError('layout');
        final stack = _reportedStack = StackTrace.current;
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'rendering',
          ),
        );
      });

  /// An [ArgumentError] that nothing caught reaches the platform.
  Future<void> whenAnUncaughtErrorReachesThePlatform() =>
      _withTheErrorHandlers('whenAnUncaughtErrorReachesThePlatform', () {
        final error = _reported = ArgumentError('bad');
        final stack = _reportedStack = StackTrace.current;
        final onError =
            PlatformDispatcher.instance.onError ??
            fail('The platform has no error handler');
        _handled = onError(error, stack);
      });

  /// The app writes [entry] on the console, after what it already logged.
  Future<void> whenTheAppLogs(LogEntry entry) async {
    _when('whenTheAppLogs');
    final logger = PlatformLogger(verbose: _verbose, write: _lines.add);
    for (final logged in _alreadyLogged) {
      logger.log(logged);
    }
    logger.log(entry);
  }

  /// A run of [name] that took [elapsed] is measured in the log (D-163).
  Future<void> whenARunIsMeasured(String name, Duration elapsed) async {
    _when('whenARunIsMeasured');
    LogMetrics(_logged).record(name, elapsed);
  }

  /// The monotonic time of the device is read twice, one right after the
  /// other.
  Future<void> whenTheClockIsReadTwice() async {
    _when('whenTheClockIsReadTwice');
    final clock = SystemClock();
    final first = clock.nowMillis();
    _readings = (first, clock.nowMillis());
  }

  /// The device waits [duration], in a zone that records the timers it
  /// starts and fires each one at once.
  Future<void> whenTheDeviceWaits(Duration duration) async {
    _when('whenTheDeviceWaits');
    await runZoned(
      () => const SystemDelay().wait(duration),
      zoneSpecification: ZoneSpecification(
        createTimer: (self, parent, zone, timerDuration, callback) {
          _timers.add(timerDuration);
          return parent.createTimer(zone, Duration.zero, callback);
        },
      ),
    );
  }

  /// The date of the device is read.
  Future<void> whenTheDateIsRead() async {
    _when('whenTheDateIsRead');
    _date = SystemClock().now();
  }

  /// The console shows exactly [lines], in order.
  void thenTheConsoleShows(List<String> lines) {
    expect(_lines, lines);
  }

  /// The Flutter error was logged once, as an error with its type, its
  /// library, the very error and its stack (D-163).
  void thenTheFlutterErrorIsLogged() {
    _expectTheReportedErrorLogged('Flutter error', {
      'error': 'StateError',
      'library': 'rendering',
    });
  }

  /// The uncaught error was logged once, as an error with its type, the very
  /// error and its stack (D-163).
  void thenTheUncaughtErrorIsLogged() {
    _expectTheReportedErrorLogged('Uncaught error', {'error': 'ArgumentError'});
  }

  /// The platform was told the error was handled, so it does not report it
  /// again (D-163).
  void thenThePlatformIsToldTheErrorWasHandled() {
    expect(_handled ?? fail('No error reached the platform'), isTrue);
  }

  /// The handler Flutter had before was called with the error: it still
  /// shows as usual in development (SEC-MOB-05).
  void thenThePreviousHandlerIsCalled() {
    expect(_previousHandlerCalls, 1);
  }

  /// The handler Flutter had before was not called: its text of the error
  /// may hold user data (SEC-MOB-05).
  void thenThePreviousHandlerIsNotCalled() {
    expect(_previousHandlerCalls, 0);
  }

  /// The run was logged as one debug line, [message] with [data] (D-163).
  void thenTheRunIsLoggedAsADebugLine(
    String message,
    Map<String, Object?> data,
  ) {
    final entry = _logged.entries.single;
    expect(entry.level, LogLevel.debug);
    expect(entry.message, message);
    expect(entry.data, data);
  }

  /// The second reading of the clock is not earlier than the first
  /// (RN-COM-52).
  void thenTheSecondReadingIsNotEarlier() {
    final (first, second) = _readings ?? fail('No when… read the clock');
    expect(second, greaterThanOrEqualTo(first));
  }

  /// The wait started exactly one timer, of [duration] (D-162).
  void thenTheDeviceStartedATimerOf(Duration duration) {
    expect(_timers, [duration]);
  }

  /// The date was read in UTC.
  void thenTheDateIsInUtc() {
    expect((_date ?? fail('No when… read the date')).isUtc, isTrue);
  }

  /// Installs the error handlers over a [FakeLogger], with a previous
  /// Flutter handler that counts its calls, runs [report] and puts back the
  /// handlers of Flutter and of the platform, even if [report] fails.
  Future<void> _withTheErrorHandlers(
    String name,
    void Function() report,
  ) async {
    _when(name);
    final flutterHandler = FlutterError.onError;
    final platformHandler = PlatformDispatcher.instance.onError;
    try {
      FlutterError.onError = (_) => _previousHandlerCalls++;
      installErrorHandlers(
        _logged,
        PlatformDispatcher.instance,
        verbose: _verbose,
      );
      report();
    } finally {
      FlutterError.onError = flutterHandler;
      PlatformDispatcher.instance.onError = platformHandler;
    }
  }

  void _expectTheReportedErrorLogged(
    String message,
    Map<String, Object?> data,
  ) {
    final entry = _logged.entries.single;
    expect(entry.level, LogLevel.error);
    expect(entry.message, message);
    expect(entry.data, data);
    expect(entry.error, same(_reported ?? fail('No when… reported an error')));
    expect(entry.stackTrace, same(_reportedStack));
  }

  void _when(String name) {
    _beforeTheWhen(name);
    if (name != 'whenTheAppLogs' && _alreadyLogged.isNotEmpty) {
      throw StateError('$name: only whenTheAppLogs writes what was logged');
    }
    _acted = true;
  }

  void _beforeTheWhen(String name) {
    if (_acted) {
      throw StateError('$name: a test has a single when… (Khorikov, p. 43-44)');
    }
  }
}
