import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'boot_state.dart';

/// How an attempt to open the app says how far it is, and the language it
/// found. It throws once the attempt is not wanted any more, so the attempt
/// stops before its next step.
typedef BootReport = void Function(double progress, [AppLanguage? language]);

/// The presenter of the start of the app (PRG-05, `pantalla-carga.md`).
///
/// Each [start] is one attempt to open it, and [playWithoutSaving] one
/// without what is on the device (RN-COM-114). The loading screen stays at least
/// [minimum], so it does not flash, and an attempt that fails or takes longer
/// than [timeout] shows the read error, so the player is never stuck. An
/// attempt that ends after that is not used: it goes to `discard`.
final class BootCubit<T extends Object> extends Cubit<BootState<T>> {
  /// Opens the app with [_attempt], or with `withoutSaving` if the player
  /// chooses so. `onReady` runs once per successful start, before the app
  /// shows.
  BootCubit(
    this._attempt, {
    required this._withoutSaving,
    this._discard,
    this._onReady,
    this._onTimeout,
    this.minimum = const Duration(milliseconds: 800),
    this.timeout = const Duration(seconds: 4),
  }) : super(BootLoading<T>());

  final Future<T> Function(BootReport report) _attempt;
  final Future<T> Function(BootReport report) _withoutSaving;
  final void Function(T value)? _discard;
  final void Function(T value)? _onReady;
  final void Function()? _onTimeout;

  /// The shortest time the loading screen shows.
  final Duration minimum;

  /// How long an attempt may take before it counts as failed.
  final Duration timeout;

  /// The number of the attempt under way: an earlier one says nothing.
  int _current = 0;

  /// Reads the device again, from the start of the loading screen.
  Future<void> start() => _open(_attempt);

  /// Opens the app without reading nor writing what is on the device.
  Future<void> playWithoutSaving() => _open(_withoutSaving);

  Future<void> _open(Future<T> Function(BootReport report) attempt) async {
    final number = ++_current;
    var language = state.language;
    var over = false;
    emit(BootLoading<T>(language: language));
    final shortest = Future<void>.delayed(minimum);
    T? value;
    try {
      final running = attempt((progress, [chosen]) {
        // A slow read must not go on behind the read error, since the player
        // may be playing without saving by then (RN-COM-114).
        if (over || number != _current || isClosed) {
          throw StateError('This attempt was abandoned');
        }
        language = chosen ?? language;
        emit(BootLoading<T>(progress: progress, language: language));
      });
      value = await running.timeout(
        timeout,
        onTimeout: () {
          unawaited(running.then(_drop, onError: (Object _) {}));
          _onTimeout?.call();
          throw TimeoutException('The device took too long', timeout);
        },
      );
    } catch (_) {
      // Whatever went wrong, the player can try again. A failed attempt logs
      // itself, and a slow one is told to `onTimeout`.
      value = null;
    }
    over = true;
    await shortest;
    if (isClosed || number != _current) {
      if (value != null) _drop(value);
      return;
    }
    if (value == null) {
      emit(BootFailed<T>(language: language));
      return;
    }
    _onReady?.call(value);
    emit(BootReady<T>(value, language: language));
  }

  void _drop(T value) => _discard?.call(value);
}
