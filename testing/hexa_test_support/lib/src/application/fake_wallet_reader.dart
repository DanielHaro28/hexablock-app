import 'package:hexa_application/hexa_application.dart';

/// The wallets of the profiles for the tests of the game use cases (D-56):
/// the honey each profile [earn]ed and what its spend history paid, read
/// with [Wallet.of] (RN-ECO-21).
///
/// A game test needs only the balance, not the progress, the levels, the
/// last wallet of the server and the economy configuration that
/// `GetWalletUseCase` reads to compute it (#370).
final class FakeWalletReader implements IWalletReader {
  /// The wallets of the entries of [_spends], with the items of [_catalog].
  FakeWalletReader(this._spends, this._catalog);

  final ISpendLedgerRepository _spends;
  final ShopCatalog _catalog;
  final Map<ProfileId, int> _earned = {};

  /// [profile] earned [jars] of honey.
  void earn(ProfileId profile, int jars) => _earned[profile] = jars;

  @override
  Future<Wallet> forProfile(ProfileId profile) async => Wallet.of(
    earnings: Earnings(_earned[profile] ?? 0, const {}),
    entries: await _spends.all(profile),
    catalog: _catalog,
  );
}
