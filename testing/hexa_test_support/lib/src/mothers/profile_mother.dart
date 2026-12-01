import 'package:hexa_application/hexa_application.dart';

/// Valid profiles for the tests, built in one place (D-176; Khorikov,
/// p. 45).
abstract final class ProfileMother {
  /// When the profiles of the tests were created.
  static final DateTime createdAt = DateTime.utc(2026, 11, 20);

  /// The guest profile of the device (RN-COM-81), created [at] ([createdAt]
  /// by default).
  static Profile guest({DateTime? at}) => Profile(
    id: ProfileId.guest,
    kind: ProfileKind.guest,
    createdAt: at ?? createdAt,
  );

  /// A signed-in account, `user-1` named Ana and created [at] ([createdAt])
  /// unless the test says otherwise.
  static Profile account({
    String id = 'user-1',
    String? displayName = 'Ana',
    DateTime? at,
  }) => Profile(
    id: ProfileId(id),
    kind: ProfileKind.account,
    displayName: displayName,
    createdAt: at ?? createdAt,
  );
}
