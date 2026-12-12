import 'game_keys.dart';
import 'wallet.dart';

/// Reads the wallet of one profile, the owner of a game, for the use cases
/// that offer a rescue or charge a power (RN-ECO-21, 22, RN-POD-11, 20).
///
/// The use cases of a game depend on this reading alone, not on how the
/// wallet is computed (DIP, ISP): `GetWalletUseCase` is the one of the app,
/// so the jar counter, the rescue offer and the charge of a power read the
/// same balance. It is called inside the command that needs it, which the
/// aspects already wrap, so it is not wrapped again (ARQ-03 §5.3).
abstract interface class IWalletReader {
  /// The wallet of [profile]: its balance, earned and spent honey and its
  /// inventory.
  Future<Wallet> forProfile(ProfileId profile);
}
