import 'package:hexa_application/hexa_application.dart';

/// The last wallet of the server while the app does not save (RN-COM-114).
final class MemoryWalletSnapshotRepository
    implements IWalletSnapshotRepository {
  final _snapshots = <ProfileId, WalletSnapshot>{};

  @override
  Future<WalletSnapshot?> read(ProfileId profile) async => _snapshots[profile];

  @override
  Future<void> write(ProfileId profile, WalletSnapshot snapshot) async =>
      _snapshots[profile] = snapshot;
}
