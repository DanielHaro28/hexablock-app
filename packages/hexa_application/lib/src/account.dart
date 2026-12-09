import 'game_keys.dart';
import 'profile.dart';
import 'session.dart';

/// What the player writes to create an account (API-01, RF-70).
///
/// [toString] leaves out the email and the password, so neither reaches a
/// log by mistake (SEC-WEB-06).
final class NewAccount {
  /// An account for [email], with [password] and the public [displayName].
  const NewAccount({
    required this.email,
    required this.password,
    required this.displayName,
  });

  /// The email the account signs in with. The API never returns it
  /// (SEC-API-03).
  final String email;

  /// The password, as the player wrote it: never trimmed nor truncated
  /// (D-52).
  final String password;

  /// The public name shown in the ranking (RN-COM-109).
  final String displayName;

  @override
  bool operator ==(Object other) =>
      other is NewAccount &&
      other.email == email &&
      other.password == password &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(email, password, displayName);

  @override
  String toString() => 'NewAccount(displayName: $displayName)';
}

/// What the player writes to sign in to an account (API-02, RF-71).
///
/// [toString] leaves out the email and the password, so neither reaches a
/// log by mistake (SEC-WEB-06).
final class Credentials {
  /// The [email] of an account and its [password].
  const Credentials({required this.email, required this.password});

  /// The email the account signs in with.
  final String email;

  /// The password, as the player wrote it: never trimmed nor truncated
  /// (D-52).
  final String password;

  @override
  bool operator ==(Object other) =>
      other is Credentials &&
      other.email == email &&
      other.password == password;

  @override
  int get hashCode => Object.hash(email, password);

  @override
  String toString() => 'Credentials(…)';
}

/// What the API answers when an account signs in: who it is and its
/// session (ARQ-03 §4).
final class SignedIn {
  /// The [account] named [displayName], signed in with [session].
  const SignedIn({
    required this.account,
    required this.displayName,
    required this.session,
  });

  /// The id of the account: its local profile id (ARQ-04 §2).
  final ProfileId account;

  /// The public name of the account (RN-COM-109).
  final String displayName;

  /// The session to keep on the device (SEC-MOB-01, D-174).
  final Session session;

  @override
  bool operator ==(Object other) =>
      other is SignedIn &&
      other.account == account &&
      other.displayName == displayName &&
      other.session == session;

  @override
  int get hashCode => Object.hash(account, displayName, session);

  @override
  String toString() => 'SignedIn($account, $displayName, $session)';
}

/// The length a password must have: 15 to 128 characters, the same rule the
/// API applies (D-52, SEC-API-02).
abstract final class PasswordRule {
  /// The fewest characters a password may have.
  static const minLength = 15;

  /// The most characters a password may have.
  static const maxLength = 128;

  /// The code the API gives in `/password` when [password] breaks the
  /// rule (`too-short` or `too-long`), or `null` if its length is right.
  ///
  /// It counts characters (Unicode code points), like the API, not UTF-16
  /// units: an emoji is one. Whether it is too common only the API knows
  /// (`too-common`).
  static String? violation(String password) {
    final length = password.runes.length;
    if (length < minLength) return 'too-short';
    if (length > maxLength) return 'too-long';
    return null;
  }
}

/// An account signs in or is created only while no other account is
/// signed in with a valid session: one that is signs out first (D-237).
///
/// So a sync of that account, which reads the active profile and then
/// sends with the session of the moment, does not send its results with
/// the token of another account (SEC-MOB-01): signing out forgets its
/// session before the new one exists, and the sync stops once the active
/// profile changes. An account whose session expired (RN-COM-87) or was
/// never kept (D-174) signs in again: no sync of its own goes out then.
abstract final class SignInRule {
  /// The `RuleFailure` code when an account is already signed in.
  static const signedIn = 'signed-in';

  /// Whether the account of [active] is signed in with a [session] that is
  /// still valid at [now], so no other may sign in.
  static bool blocks(Profile active, Session? session, DateTime now) =>
      active.kind == ProfileKind.account &&
      session != null &&
      session.isValidAt(now);
}
