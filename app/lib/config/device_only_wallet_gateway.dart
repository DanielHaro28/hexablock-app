import 'package:hexa_application/hexa_application.dart';

/// The wallet API until `HttpWalletGateway` arrives (ECO-02, PR 2 of 2):
/// the account's honey stays on the device, as it was before ECO-02.
///
/// [fetch] answers a wallet with nothing in it, so the download at sign-in
/// joins no entry and keeps an earned honey of 0, which `GetWalletUseCase`
/// never takes over the device's (RN-ECO-12, 31). [pushSpends] throws a
/// `NetworkException`, as without connection, so an entry stays pending
/// (RN-ECO-30); no entry exists yet, since nothing spends before POD-02
/// and TND-01.
final class DeviceOnlyWalletGateway implements IWalletGateway {
  /// The gateway.
  const DeviceOnlyWalletGateway();

  @override
  Future<RemoteWallet> fetch() async =>
      RemoteWallet(earned: 0, spent: 0, inventory: const {}, history: const []);

  @override
  Future<SpendsResult> pushSpends(List<SpendEntry> entries) =>
      Future.error(const NetworkException());
}
