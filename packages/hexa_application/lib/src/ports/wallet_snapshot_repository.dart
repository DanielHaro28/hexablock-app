import '../game_keys.dart';
import '../wallet.dart';

/// The last wallet the server sent for each account (RN-ECO-31). The guest
/// has none: its honey is only computed on the phone (RN-ECO-35).
///
/// The adapters throw a `PersistenceException` if the device cannot be read
/// or written (D-39).
abstract interface class IWalletSnapshotRepository {
  /// The last wallet of [profile], or `null` if the server never sent one.
  Future<WalletSnapshot?> read(ProfileId profile);

  /// Keeps [snapshot] as the wallet of [profile].
  Future<void> write(ProfileId profile, WalletSnapshot snapshot);
}
