import 'package:hexa_application/hexa_application.dart';

/// A device that never has a network, for the app that does not sync
/// (RN-COM-114, D-288).
final class OfflineConnectivity implements IConnectivity {
  /// Always offline.
  const OfflineConnectivity();

  @override
  Future<bool> isOnline() async => false;

  @override
  Stream<bool> get changes => const Stream.empty();
}
