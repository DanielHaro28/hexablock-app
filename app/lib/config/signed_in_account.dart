import 'package:flutter/foundation.dart';
import 'package:hexa_application/hexa_application.dart';

/// The account signed in on the device, or `null` for the guest (API-02,
/// API-07).
///
/// `main` [load]s it before the first frame, from what the device keeps
/// (D-238), and the settings load it again each time they open. Then
/// `RememberSignedInAccount` sets it once Register or Login activates an
/// account, and the settings clear it once «Cerrar sesión» worked. The
/// settings listen to it: with an account they show «Sesión iniciada como»
/// with its display name and «Cerrar sesión», and no longer offer to sign
/// in (D-237).
final class SignedInAccount extends ValueNotifier<Profile?> {
  /// Nobody signed in until [load] reads the device with [_read].
  SignedInAccount(this._read) : super(null);

  final ICommandService<(), Profile?> _read;

  /// How many times the account was set, to tell a [load] that a sign-in
  /// or a sign-out came while it was reading.
  int _changes = 0;

  /// Sets the account that signed in, or `null` once it signed out.
  @override
  set value(Profile? account) {
    _changes++;
    super.value = account;
  }

  /// Reads the account signed in on the device. If it cannot be read, the
  /// settings show the guest: the aspects log the failure, and the player
  /// did not ask for anything. If the account was set while it was reading
  /// (a sign-in or a sign-out), what it read is old and is dropped.
  Future<void> load() async {
    final before = _changes;
    final result = await _read.execute(());
    if (_changes != before) return;
    super.value = switch (result) {
      Right(value: final account) => account,
      Left() => null,
    };
  }
}
