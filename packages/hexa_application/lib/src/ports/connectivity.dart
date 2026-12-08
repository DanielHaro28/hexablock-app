/// Whether the device has a network (ARQ-03 §4, RN-COM-82, 86, API-08).
///
/// Playing never asks: the game works the same with or without network
/// (RN-COM-82). Only the sync of the progress waits for it, to send the
/// queue when the network comes back (RN-COM-86).
///
/// Having a network is not the same as reaching the API: a request can
/// still fail, and then it is a `NetworkException` like any other (D-204).
/// Its adapter is `ConnectivityAdapter`, in the platform of the app.
abstract interface class IConnectivity {
  /// Whether the device has a network now. Never throws: when the platform
  /// cannot tell, it is `true`, and the request decides.
  Future<bool> isOnline();

  /// The network of the device as it changes. Right after a listener
  /// starts, the first value may be the state the device already has, as
  /// Android reports it when it is listened to; after it, each value is a
  /// change, so two in a row are never the same. A listener compares each
  /// value with the last one it knew. It never fails.
  Stream<bool> get changes;
}
