import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hexa_application/hexa_application.dart';

/// Whether the device has a network, through `connectivity_plus` (ARQ-03
/// §4, API-08).
///
/// The device has a network when the platform reports any connection but
/// `none`: Wi-Fi, mobile data, ethernet, a VPN… The plugin only knows the
/// connections of the device, not whether the API answers; a request that
/// cannot reach it is still a `NetworkException` (D-204).
///
/// It never throws, as [IConnectivity] asks: when the platform fails,
/// [isOnline] is `true` and the request decides, and [changes] skips the
/// failure. On Android, [changes] first gives the state the device already
/// has, as the system reports it to each new listener.
final class ConnectivityAdapter implements IConnectivity {
  /// The network of the device, as [_connectivity] reports it.
  ConnectivityAdapter(this._connectivity);

  final Connectivity _connectivity;

  @override
  Future<bool> isOnline() async {
    try {
      return _online(await _connectivity.checkConnectivity());
    } on Exception {
      return true;
    }
  }

  @override
  Stream<bool> get changes => _connectivity.onConnectivityChanged
      .map(_online)
      .handleError((Object _) {})
      .distinct();

  static bool _online(List<ConnectivityResult> connections) =>
      connections.any((connection) => connection != ConnectivityResult.none);
}
