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
  const WalletReady(this.balance);

  /// Earned minus spent honey; negative after two phones spent offline
  /// (RN-ECO-32).
  final int balance;

  /// Whether honey cannot be spent until the balance is 0 again: the
  /// counter says why (RN-ECO-41).
  bool get isNegative => balance < 0;

  @override
  bool operator ==(Object other) =>
      other is WalletReady && other.balance == balance;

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
