import 'dart:async';

import 'package:hexa_application/hexa_application.dart';

/// The network of the device, switched by hand (D-56, ESTRATEGIA-PRUEBAS
/// §4): a test calls [goOffline] or [goOnline], and [changes] reports it
/// only when the value changes. As `ConnectivityAdapter` does on Android,
/// [changes] first gives each new listener the state the device has.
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
  Stream<bool> get changes => Stream.multi((listener) {
    listener.add(_online);
    final forwarded = _changes.stream.listen(
      listener.add,
      onDone: listener.close,
    );
    listener.onCancel = forwarded.cancel;
  }, isBroadcast: true);

  /// Closes [changes].
  Future<void> close() => _changes.close();

  void _set(bool online) {
    if (online == _online) return;
    _online = online;
    _changes.add(online);
  }
}
