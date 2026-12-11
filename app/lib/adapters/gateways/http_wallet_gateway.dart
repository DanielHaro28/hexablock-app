import 'package:hexa_application/hexa_application.dart';

import '../mappers/wallet_mapper.dart';
import 'api_client.dart';

/// The honey of the account in the API (`getMyWallet` and `recordSpends`
/// of `openapi.yaml`, RN-ECO-30 to 34), through [ApiClient] (D-203).
///
/// It sends only spend entries, never earned honey (RN-ECO-31). The token
/// goes out with each request, as both carry `bearerAuth`; a 401 forgets
/// it and comes out as a `SessionExpiredException` (RN-COM-87), and every
/// other error is the one [ApiClient] translates, as for the progress. An
/// answer the [WalletMapper] does not take is a `NetworkException` with
/// `timeout`, like any answer the app cannot use (D-204, SEC-MOB-06): the
/// entries stay pending, and sending them again is safe (RN-ECO-30).
final class HttpWalletGateway implements IWalletGateway {
  /// The gateway over [_api].
  const HttpWalletGateway(this._api);

  final ApiClient _api;

  static const _mapper = WalletMapper();

  @override
  Future<SpendsResult> pushSpends(List<SpendEntry> entries) async =>
      _mapper.readResult(
        await _api.postJson(
          '/v1/me/wallet/spends',
          _mapper.batchOf(entries),
          authenticated: true,
        ),
        entries,
      ) ??
      (throw const NetworkException(timeout: true));

  @override
  Future<RemoteWallet> fetch() async =>
      _mapper.readWallet(
        await _api.getJson('/v1/me/wallet', authenticated: true),
      ) ??
      (throw const NetworkException(timeout: true));
}
