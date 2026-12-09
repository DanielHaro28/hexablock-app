import 'package:flutter/widgets.dart';

/// The keys of the parts of the account screen, so a test finds them
/// without knowing which widgets draw them (D-176).
abstract final class AccountKeys {
  /// The button that closes the screen.
  static const close = ValueKey<String>('account-close');

  /// The tab that signs in (API-02).
  static const signInTab = ValueKey<String>('account-sign-in-tab');

  /// The tab that creates an account (API-01).
  static const createTab = ValueKey<String>('account-create-tab');

  /// The field of the public name (RN-COM-109).
  static const displayName = ValueKey<String>('account-display-name');

  /// The field of the email.
  static const email = ValueKey<String>('account-email');

  /// The field of the password.
  static const password = ValueKey<String>('account-password');

  /// The note that belongs to no field: no connection, too many attempts.
  static const notice = ValueKey<String>('account-notice');

  /// The button that sends the form.
  static const send = ValueKey<String>('account-send');

  /// The link that closes the screen and goes on as a guest.
  static const continueAsGuest = ValueKey<String>('account-continue-as-guest');

  /// The sheet asking whether to import the guest's progress (API-06).
  static const guestImportSheet = ValueKey<String>(
    'account-guest-import-sheet',
  );

  /// The primary action on the guest progress sheet («Sí, pasarlo»).
  static const guestImportAccept = ValueKey<String>(
    'account-guest-import-accept',
  );

  /// The secondary action on the guest progress sheet («Ahora no»).
  static const guestImportSkip = ValueKey<String>('account-guest-import-skip');
}
