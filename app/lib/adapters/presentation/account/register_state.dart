import 'package:hexa_application/hexa_application.dart';

/// A field of the form that creates an account (API-01).
enum AccountField {
  /// The public name shown in the ranking (RN-COM-109).
  displayName,

  /// The email the account signs in with.
  email,

  /// The password (D-52).
  password,
}

/// What the screen that creates an account shows (API-01).
final class RegisterState {
  /// The form, [online] or not, while [sending] or not, with the code of
  /// each field the API or the use case refused in [fieldErrors], a
  /// [failure] that belongs to no field, and the [account] once created.
  const RegisterState({
    this.online = true,
    this.sending = false,
    this.fieldErrors = const {},
    this.failure,
    this.account,
  });

  /// Whether the device has a network; without one the form cannot be sent
  /// and the player goes on as a guest.
  final bool online;

  /// Whether the account is being created.
  final bool sending;

  /// The code of each field that was refused (`too-short`, `email-taken`…),
  /// shown next to it in the player's language (RN-COM-109).
  final Map<AccountField, String> fieldErrors;

  /// Why the last attempt failed when no field is to blame, or `null`: no
  /// connection, too many attempts or an unexpected error.
  final AppFailure? failure;

  /// The profile of the account once it is created and active, or `null`.
  final Profile? account;

  /// Whether the player may send the form now.
  bool get canSend => online && !sending && account == null;

  /// This state with the values given.
  RegisterState copyWith({bool? online}) => RegisterState(
    online: online ?? this.online,
    sending: sending,
    fieldErrors: fieldErrors,
    failure: failure,
    account: account,
  );

  @override
  bool operator ==(Object other) =>
      other is RegisterState &&
      other.online == online &&
      other.sending == sending &&
      other.fieldErrors.length == fieldErrors.length &&
      fieldErrors.entries.every((e) => other.fieldErrors[e.key] == e.value) &&
      other.failure == failure &&
      other.account == account;

  @override
  int get hashCode => Object.hash(
    online,
    sending,
    Object.hashAllUnordered(
      fieldErrors.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    failure,
    account,
  );
}
