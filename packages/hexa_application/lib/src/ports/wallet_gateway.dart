import '../wallet.dart';
import '../wallet_sync.dart';

/// The honey of the account in the API (ARQ-03 §4, RN-ECO-30 to 34,
/// D-263). The phone only sends spend entries: never earned honey
/// (RN-ECO-31).
abstract interface class IWalletGateway {
  /// Sends [entries], at most [SpendsResult.maxEntries], and gives what the
  /// server did with each one, in the same order, and the wallet of the
  /// account after keeping the accepted ones
  /// (`POST /v1/me/wallet/spends`, RN-ECO-30, 33).
  ///
  /// The server keeps the entries by id, so sending one again is safe
  /// (RN-ECO-30, 32). Throws a `NetworkException` if the API cannot be
  /// reached or answers what the contract does not allow, and a
  /// `SessionExpiredException` if it rejects the session (RN-COM-87).
  Future<SpendsResult> pushSpends(List<SpendEntry> entries);

  /// The wallet of the account: the honey the server computed, the jars
  /// spent, the inventory and every entry it keeps (`GET /v1/me/wallet`,
  /// RN-ECO-31, 34).
  ///
  /// Throws as [pushSpends] does.
  Future<RemoteWallet> fetch();
}
