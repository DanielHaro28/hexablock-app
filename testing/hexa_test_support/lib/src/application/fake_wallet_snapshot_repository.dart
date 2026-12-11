import 'package:hexa_application/hexa_application.dart';

/// The last wallets of the server in memory for the use case tests (D-56),
/// one per profile, as `DriftWalletSnapshotRepository` keeps them.
final class FakeWalletSnapshotRepository implements IWalletSnapshotRepository {
  /// No wallet yet, or the [sent] ones by profile.
  FakeWalletSnapshotRepository([Map<ProfileId, WalletSnapshot> sent = const {}])
    : _snapshots = Map.of(sent);

  final Map<ProfileId, WalletSnapshot> _snapshots;

  @override
  Future<WalletSnapshot?> read(ProfileId profile) async => _snapshots[profile];

  @override
  Future<void> write(ProfileId profile, WalletSnapshot snapshot) async =>
      _snapshots[profile] = snapshot;
}
