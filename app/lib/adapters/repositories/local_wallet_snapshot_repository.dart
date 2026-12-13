import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';

import 'stores/wallet_snapshot_storage.dart';

/// Last server wallet snapshot per account over [WalletSnapshotStorage]
/// (ARQ-04 §2, RN-ECO-31, D-263).
final class LocalWalletSnapshotRepository implements IWalletSnapshotRepository {
  /// Creates a wallet snapshot repository backed by [_storage].
  const LocalWalletSnapshotRepository(this._storage);

  final WalletSnapshotStorage _storage;

  @override
  Future<WalletSnapshot?> read(ProfileId profile) async {
    final row = await _storage.read(profile.value);
    return row == null ? null : _snapshotOf(row);
  }

  @override
  Future<void> write(ProfileId profile, WalletSnapshot snapshot) =>
      _storage.upsert((
        profileId: profile.value,
        earned: snapshot.earned,
        spent: snapshot.spent,
        inventoryJson: jsonEncode(snapshot.inventory),
        updatedAtMs: snapshot.updatedAt.toUtc().millisecondsSinceEpoch,
      ));

  static WalletSnapshot _snapshotOf(StoredWalletSnapshot row) {
    final Object? decoded;
    try {
      decoded = jsonDecode(row.inventoryJson);
    } on FormatException {
      throw const PersistenceException();
    }
    return WalletSnapshot(
      earned: row.earned,
      spent: row.spent,
      inventory: switch (decoded) {
        final Map<String, Object?> json => {
          for (final MapEntry(:key, :value) in json.entries)
            key: switch (value) {
              final int units => units,
              _ => throw const PersistenceException(),
            },
        },
        _ => throw const PersistenceException(),
      },
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row.updatedAtMs,
        isUtc: true,
      ),
    );
  }
}
