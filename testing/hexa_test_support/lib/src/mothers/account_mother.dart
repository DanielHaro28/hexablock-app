import 'package:hexa_application/hexa_application.dart';

import 'profile_mother.dart';
import 'session_mother.dart';

/// Accounts for the tests, built in one place (D-176; Khorikov, p. 45).
///
/// No real data: the email is on the reserved `.test` domain and the
/// password is invented (SEC-AGT-09).
abstract final class AccountMother {
  /// The email of the accounts of the tests.
  static const email = 'ana@hexablock.test';

  /// A password of 26 characters, inside the rule of D-52.
  static const password = 'tortuga violeta en la nube';

  /// The display name of the accounts of the tests, as in [ProfileMother].
  static const displayName = 'Ana';

  /// The id the API gives the account of the tests, as in [ProfileMother].
  static const id = 'user-1';

  /// What the player writes to create the account; another [password] if
  /// the test says so.
  static NewAccount newAccount({String password = password}) =>
      NewAccount(email: email, password: password, displayName: displayName);

  /// What the player writes to sign in to the account of the tests;
  /// another [email] or [password] if the test says so.
  static Credentials credentials({
    String email = email,
    String password = password,
  }) => Credentials(email: email, password: password);

  /// A password of exactly [length] characters.
  static String passwordOf(int length) => 'a' * length;

  /// What the API answers when the account is created or signs in: [id]
  /// named [displayName] (another one if the test says so), with the
  /// session of [SessionMother].
  static SignedIn signedIn({String displayName = displayName}) => SignedIn(
    account: const ProfileId(id),
    displayName: displayName,
    session: SessionMother.of(),
  );
}
