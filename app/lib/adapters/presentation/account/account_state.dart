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

/// Where the guest-progress import prompt stands after signing in or
/// registering (API-06, RN-COM-88).
enum GuestImportStep {
  /// Not asking: either not signed in yet, the guest has no progress, or the
  /// player already answered.
  none,

  /// Asking the player whether to import the guest's progress.
  asking,

  /// Consolidating the guest's progress into the account.
  importing,
}

/// What the account screen shows (API-01, API-02, API-06).
final class AccountState {
  /// The form of the tab [mode], [online] or not, while [sending] or not,
  /// with the code of each field the API or the use case refused in
  /// [fieldErrors], a [failure] that belongs to no field, the [account]
  /// once it is created or signed in, and the [guestImport] step with any
  /// [guestImportFailure] if the import failed.
  const AccountState({
    this.mode = AccountMode.signIn,
    this.online = true,
    this.sending = false,
    this.fieldErrors = const {},
    this.failure,
    this.account,
    this.guestImport = GuestImportStep.none,
    this.guestImportFailure,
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

  /// Whether the screen is asking to import the guest's progress or
  /// importing it (API-06, RN-COM-88).
  final GuestImportStep guestImport;

  /// Why importing the guest's progress failed, or `null`.
  final AppFailure? guestImportFailure;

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

  /// Whether the guest-progress import sheet is open.
  bool get askingGuestImport => guestImport != GuestImportStep.none;

  /// Whether the guest's progress is being consolidated into the account.
  bool get importingGuestProgress => guestImport == GuestImportStep.importing;

  /// Whether the account flow is complete and the screen can close.
  bool get done => account != null && guestImport == GuestImportStep.none;

  /// This state with the values given.
  AccountState copyWith({bool? online}) => AccountState(
    mode: mode,
    online: online ?? this.online,
    sending: sending,
    fieldErrors: fieldErrors,
    failure: failure,
    account: account,
    guestImport: guestImport,
    guestImportFailure: guestImportFailure,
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
      other.account == account &&
      other.guestImport == guestImport &&
      other.guestImportFailure == guestImportFailure;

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
    guestImport,
    guestImportFailure,
  );
}
