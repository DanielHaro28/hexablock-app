import 'dart:async';

import 'package:hexa_application/hexa_application.dart';

/// The network of the device, switched by hand (D-56, ESTRATEGIA-PRUEBAS
/// §4): a test calls [goOffline] or [goOnline], and [changes] reports it
/// only when the value changes, like `ConnectivityAdapter`.
final class FakeConnectivity implements IConnectivity {
  /// A device that has a network, unless it starts offline with `false`.
  FakeConnectivity([this._online = true]);

  bool _online;
  final _changes = StreamController<bool>.broadcast(sync: true);

  /// Whether the device has a network now.
  bool get online => _online;

  /// The device loses the network.
  void goOffline() => _set(false);

  /// The network comes back.
  void goOnline() => _set(true);

  @override
  Future<bool> isOnline() async => _online;

  @override
  Stream<bool> get changes => _changes.stream;

  /// Closes [changes].
  Future<void> close() => _changes.close();

  void _set(bool online) {
    if (online == _online) return;
    _online = online;
    _changes.add(online);
  }
}
