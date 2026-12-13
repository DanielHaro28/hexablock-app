import 'game_keys.dart';
import 'wallet.dart';

/// Reads the wallet of one profile, for the use cases that offer a rescue,
/// charge a power, buy in the shop or choose a bought theme or avatar
/// (RN-ECO-21, 22, RN-POD-11, 20, RN-TND-10, 20, 21).
///
/// Those use cases depend on this reading alone, not on how the wallet is
/// computed (DIP, ISP): `GetWalletUseCase` is the one of the app, so the jar
/// counter, the rescue offer, the charge of a power, a purchase and the
/// inventory of themes and avatars read the same wallet. It is called inside the command that needs it, which the
/// aspects already wrap, so it is not wrapped again (ARQ-03 §5.3).
abstract interface class IWalletReader {
  /// The wallet of [profile]: its balance, earned and spent honey and its
  /// inventory.
  Future<Wallet> forProfile(ProfileId profile);
}
