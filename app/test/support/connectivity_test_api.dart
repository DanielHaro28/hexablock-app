import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/platform/connectivity_adapter.dart';

/// The network of the device through `ConnectivityAdapter`, as a test sees
/// it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// `given…` sets what the platform reports and returns this API so the
/// calls chain; a single `when…` asks whether there is a network or hears
/// its changes; and `then…` checks the answer. The platform is a fake
/// behind the platform interface of `connectivity_plus`, so no test asks
/// the device.
final class ConnectivityTestApi {
  /// Starts with a platform that reports no connection.
  ConnectivityTestApi() {
    final previous = ConnectivityPlatform.instance;
    ConnectivityPlatform.instance = _platform;
    addTearDown(() => ConnectivityPlatform.instance = previous);
  }

  final _platform = _FakeConnectivityPlatform();
  bool? _online;
  final _changes = <bool>[];

  /// The device has [connections] now.
  ConnectivityTestApi givenTheDeviceHas(List<ConnectivityResult> connections) {
    _platform.now = connections;
    return this;
  }

  /// The platform fails when it is asked, as a plugin that is missing.
  ConnectivityTestApi givenThePlatformCannotTell() {
    _platform.fails = true;
    return this;
  }

  /// The platform reports [events], in order: each a list of connections,
  /// or an [Exception] it fails with.
  ConnectivityTestApi givenThePlatformReports(List<Object> events) {
    _platform.events = events;
    return this;
  }

  /// The app asks whether the device has a network.
  Future<void> whenTheNetworkIsChecked() async {
    _online = await _adapter().isOnline();
  }

  /// The app hears the changes of the network until the platform stops.
  Future<void> whenTheChangesAreHeard() =>
      _adapter().changes.forEach(_changes.add);

  /// The device has a network.
  void thenTheDeviceIsOnline() => expect(_online, isTrue);

  /// The device has no network.
  void thenTheDeviceIsOffline() => expect(_online, isFalse);

  /// The app heard [changes], in order.
  void thenTheChangesAre(List<bool> changes) => expect(_changes, changes);

  ConnectivityAdapter _adapter() => ConnectivityAdapter(Connectivity());
}

/// The connections of the platform, as a test sets them (D-56).
final class _FakeConnectivityPlatform extends ConnectivityPlatform {
  List<ConnectivityResult> now = const [ConnectivityResult.none];
  bool fails = false;
  List<Object> events = const [];

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      fails ? throw PlatformException(code: 'unavailable') : now;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged {
    final controller = StreamController<List<ConnectivityResult>>();
    for (final event in events) {
      switch (event) {
        case final List<ConnectivityResult> connections:
          controller.add(connections);
        case final Exception error:
          controller.addError(error);
      }
    }
    unawaited(controller.close());
    return controller.stream;
  }
}
