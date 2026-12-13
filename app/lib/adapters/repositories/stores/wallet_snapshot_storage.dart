import 'package:hexa_application/hexa_application.dart';

/// Plain storage record for a wallet snapshot (`wallet_snapshot` table,
/// ARQ-04 §2, D-263).
typedef StoredWalletSnapshot = ({
  String profileId,
  int earned,
  int spent,
  String inventoryJson,
  int updatedAtMs,
});

/// Persistence driver for the last server wallet snapshot per profile.
///
/// Implementations translate storage errors into [PersistenceException] (D-39).
abstract interface class WalletSnapshotStorage {
  /// Reads the snapshot for [profileId], or `null` if absent.
  Future<StoredWalletSnapshot?> read(String profileId);

  /// Inserts or updates [snapshot].
  Future<void> upsert(StoredWalletSnapshot snapshot);
}
