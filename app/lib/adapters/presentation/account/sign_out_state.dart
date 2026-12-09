import 'package:hexa_application/hexa_application.dart';

/// What «Cerrar sesión» in the settings shows (API-07).
final class SignOutState {
  /// Signing out or not, with the [failure] of the last attempt and the
  /// [guest] profile once the account signed out.
  const SignOutState({this.signingOut = false, this.failure, this.guest});

  /// Whether the sign-out is running; the link ignores taps meanwhile.
  final bool signingOut;

  /// Why the last sign-out failed, or `null`; the account is still signed
  /// in, and the text comes from the ARB files.
  final AppFailure? failure;

  /// The guest profile, active again with its own progress, once the last
  /// sign-out worked (RN-COM-89), or `null`.
  final Profile? guest;

  @override
  bool operator ==(Object other) =>
      other is SignOutState &&
      other.signingOut == signingOut &&
      other.failure == failure &&
      other.guest == guest;

  @override
  int get hashCode => Object.hash(signingOut, failure, guest);
}
