import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'sign_out_state.dart';

/// The presenter of «Cerrar sesión» in the settings (API-07, RF-71,
/// ARQ-03 §4): it runs `Logout`, which forgets the session (SEC-MOB-04) and
/// makes the guest the active profile again (RN-COM-89, D-06).
///
/// It holds no rules: it shows that the sign-out is running, the failure if
/// it did not work, or the guest once it did, so the settings stop showing
/// the account. A tap while one is running does nothing.
final class SignOutCubit extends Cubit<SignOutState> {
  /// A presenter over [logout], already wrapped by its aspects.
  SignOutCubit({required this._logout}) : super(const SignOutState());

  final ICommandService<(), Profile> _logout;

  /// The player taps «Cerrar sesión».
  Future<void> signOut() async {
    if (state.signingOut) return;
    emit(const SignOutState(signingOut: true));
    final result = await _logout.execute(());
    if (isClosed) return;
    emit(switch (result) {
      Right(:final value) => SignOutState(guest: value),
      Left(:final value) => SignOutState(failure: value),
    });
  }
}
