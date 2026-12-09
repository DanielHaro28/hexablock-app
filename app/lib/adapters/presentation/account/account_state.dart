import 'package:hexa_application/hexa_application.dart';

/// A field of the account form (API-01, API-02).
enum AccountField {
  /// The public name shown in the ranking (RN-COM-109); only when creating
  /// an account.
  displayName,

  /// The email the account signs in with.
  email,

  /// The password (D-52).
  password,
}

/// The tab of the account screen.
enum AccountMode {
  /// «Iniciar sesión»: email and password (API-02).
  signIn,

  /// «Crear cuenta»: display name, email and password (API-01).
  create,
}

/// What the account screen shows (API-01, API-02).
final class AccountState {
  /// The form of the tab [mode], [online] or not, while [sending] or not,
  /// with the code of each field the API or the use case refused in
  /// [fieldErrors], a [failure] that belongs to no field, and the
  /// [account] once it is created or signed in.
  const AccountState({
    this.mode = AccountMode.signIn,
    this.online = true,
    this.sending = false,
    this.fieldErrors = const {},
    this.failure,
    this.account,
  });

  /// The tab the player is on.
  final AccountMode mode;

  /// Whether the device has a network; without one the form cannot be sent
  /// and the player goes on as a guest.
  final bool online;

  /// Whether the form is being sent.
  final bool sending;

  /// The code of each field that was refused (`too-short`, `email-taken`…),
  /// shown next to it in the player's language (RN-COM-109).
  final Map<AccountField, String> fieldErrors;

  /// Why the last attempt failed when no field is to blame, or `null`: the
  /// credentials did not match (D-210), another account is signed in
  /// (D-237), no connection, too many attempts or an unexpected error.
  final AppFailure? failure;

  /// The profile of the account once it is created or signed in and
  /// active, or `null`.
  final Profile? account;

  /// The failure of a sign-in whose credentials the API refused: the
  /// whole form, without a field (D-210, `DioApiClient`).
  static const credentialsRefusedFailure = ValidationFailure({
    '': 'invalid-credentials',
  });

  /// Whether the API refused the credentials of a sign-in. The screen
  /// tells it under the password, as the design draws it, with a text that
  /// never says which of the two was wrong (SEC-API-02).
  bool get credentialsRefused => failure == credentialsRefusedFailure;

  /// Whether another account is signed in, so this one cannot sign in or
  /// be created until it signs out (D-237).
  bool get signedInAlready => switch (failure) {
    RuleFailure(code: SignInRule.signedIn) => true,
    _ => false,
  };

  /// Whether the player may send the form now.
  bool get canSend => online && !sending && account == null;

  /// This state with the values given.
  AccountState copyWith({bool? online}) => AccountState(
    mode: mode,
    online: online ?? this.online,
    sending: sending,
    fieldErrors: fieldErrors,
    failure: failure,
    account: account,
  );

  @override
  bool operator ==(Object other) =>
      other is AccountState &&
      other.mode == mode &&
      other.online == online &&
      other.sending == sending &&
      other.fieldErrors.length == fieldErrors.length &&
      fieldErrors.entries.every((e) => other.fieldErrors[e.key] == e.value) &&
      other.failure == failure &&
      other.account == account;

  @override
  int get hashCode => Object.hash(
    mode,
    online,
    sending,
    Object.hashAllUnordered(
      fieldErrors.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    failure,
    account,
  );
}
