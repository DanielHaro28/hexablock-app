import 'package:hexa_application/hexa_application.dart';

/// What the jar counter shows (RN-ECO-40, 41).
sealed class WalletState {
  const WalletState();
}

/// The wallet is being read: the counter shows nothing yet.
final class WalletLoading extends WalletState {
  /// While loading.
  const WalletLoading();

  @override
  bool operator ==(Object other) => other is WalletLoading;

  @override
  int get hashCode => (WalletLoading).hashCode;
}

/// The balance of the active profile, in jars.
final class WalletReady extends WalletState {
  /// A wallet with [balance] jars.
  const WalletReady(this.balance, {this.wallet});

  /// The wallet it was read from, which the power bar asks for units and
  /// prices (RN-POD-40), or `null` if only the balance is known.
  final Wallet? wallet;

  /// Earned minus spent honey; negative after two phones spent offline
  /// (RN-ECO-32).
  final int balance;

  /// Whether honey cannot be spent until the balance is 0 again: the
  /// counter says why (RN-ECO-41).
  bool get isNegative => balance < 0;

  @override
  bool operator ==(Object other) =>
      other is WalletReady &&
      other.balance == balance &&
      _sameUnits(other.wallet?.inventory, wallet?.inventory);

  /// Using a power from the inventory changes no jars, only its units.
  static bool _sameUnits(Map<String, int>? one, Map<String, int>? other) {
    if (one == null || other == null) return true;
    return one.length == other.length &&
        one.entries.every((entry) => other[entry.key] == entry.value);
  }

  @override
  int get hashCode => balance.hashCode;

  @override
  String toString() => 'WalletReady($balance)';
}

/// The wallet could not be read: the counter shows nothing, and every game
/// can still be played (RNF-35).
final class WalletUnknown extends WalletState {
  /// A wallet that could not be read.
  const WalletUnknown();

  @override
  bool operator ==(Object other) => other is WalletUnknown;

  @override
  int get hashCode => (WalletUnknown).hashCode;
}
