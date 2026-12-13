import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'wallet_state.dart';

/// The presenter of the jar counter (RN-ECO-40, ARQ-03 §4): the balance of
/// the active profile, read with [_getWallet].
///
/// There is one for the whole app, so the home, the shop and each game
/// show the same counter; whoever changes the wallet (a game that ends, a
/// purchase, a power, a sign-in, a sign-out or a sync) calls [load] again.
/// While it reads again, it keeps showing the balance it had. If a [load]
/// is asked while another one reads, only the last one shows what it read:
/// the one before may have read the profile that was active before a
/// sign-in or a sign-out (RN-ECO-36). It holds no rules: the balance comes
/// from the use case.
final class WalletCubit extends Cubit<WalletState> {
  /// A presenter that reads the wallet with [_getWallet].
  WalletCubit(this._getWallet) : super(const WalletLoading());

  final ICommandService<(), Wallet> _getWallet;

  /// How many times [load] was asked.
  int _asked = 0;

  /// Reads the wallet of the active profile again. Once the presenter is
  /// closed, it reads nothing.
  Future<void> load() async {
    if (isClosed) return;
    final asked = ++_asked;
    final result = await _getWallet.execute(());
    if (isClosed || asked != _asked) return;
    emit(switch (result) {
      Right(value: final wallet) => WalletReady(wallet.balance, wallet: wallet),
      Left() => const WalletUnknown(),
    });
  }
}
