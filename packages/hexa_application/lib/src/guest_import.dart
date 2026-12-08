/// Asks whether the guest has progress on the device to import, after a
/// sign-in (RN-COM-88, D-05).
///
/// It carries nothing: it is a type of its own, as `Credentials` or
/// `LeaderboardQuery`, so the use case is registered and found by a
/// signature no other command without parameters shares.
final class CheckGuestProgress {
  /// The only question there is.
  const CheckGuestProgress();
}

/// Imports the guest's progress into the active account, when the player
/// accepts after signing in (RN-COM-88, D-226).
///
/// It carries nothing, and is a type of its own for the same reason as
/// [CheckGuestProgress].
final class ImportGuestProgress {
  /// The only import there is.
  const ImportGuestProgress();
}

/// What an import of the guest's progress did (RN-COM-88, D-226).
final class GuestImport {
  /// An import that took [taken] games and shapes of the guest, of which
  /// [saved] changed the account's progress.
  const GuestImport({required this.taken, required this.saved});

  /// An import with nothing to take.
  static const nothing = GuestImport(taken: 0, saved: 0);

  /// How many games and shapes the guest gave to the account, and forgot
  /// (D-226).
  final int taken;

  /// How many of them changed the account's progress, so their new
  /// results wait to be sent (RN-COM-86): the others the account already
  /// beat or matched.
  final int saved;

  @override
  bool operator ==(Object other) =>
      other is GuestImport && other.taken == taken && other.saved == saved;

  @override
  int get hashCode => Object.hash(taken, saved);

  @override
  String toString() => 'GuestImport(taken: $taken, saved: $saved)';
}
