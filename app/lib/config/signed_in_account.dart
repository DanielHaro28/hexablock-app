import 'package:flutter/foundation.dart';
import 'package:hexa_application/hexa_application.dart';

/// The account that signed in or was created while the app is open, or
/// `null` for the guest (API-02).
///
/// `RememberSignedInAccount` sets it once Register or Login activates the
/// account, and the settings listen to it: they show «Sesión iniciada como» with
/// its display name and no longer offer to sign in (D-237). It lives in
/// memory only. Reading the active profile when the app opens arrives with
/// NAV-06, and clearing it on a sign-out with API-07.
final class SignedInAccount extends ValueNotifier<Profile?> {
  /// Nobody signed in yet.
  SignedInAccount() : super(null);
}
