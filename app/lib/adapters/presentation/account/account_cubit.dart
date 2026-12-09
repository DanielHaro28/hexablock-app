import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'account_state.dart';

/// The presenter of the account screen, which signs in (API-02), creates
/// an account (API-01) and asks to import the guest's progress (API-06,
/// RN-COM-88, ARQ-03 §4).
///
/// It holds no rules: the length of the password is checked by
/// `RegisterUseCase`, which answers `too-short` without sending anything
/// (D-52); whether another account is signed in, by both use cases, which
/// answer `signed-in` (D-237); whether the guest has progress and how it
/// consolidates, by `HasGuestProgressUseCase` and
/// `ImportGuestProgressUseCase` (D-225, D-226); and the rest by the API. It
/// only sorts each failure out: the code of a field goes next to that field
/// (RN-COM-109), and anything else, such as credentials that do not match
/// (D-210), no connection or too many attempts (D-183), is shown once for
/// the whole form. Without a network the form cannot be sent and the player
/// goes on as a guest; while it is being sent, it cannot be sent again, so
/// two sign-ins never run at once (D-237).
final class AccountCubit extends Cubit<AccountState> {
  /// A presenter over [register], [login], [hasGuestProgress] and
  /// [importGuestProgress], already wrapped by their aspects, that follows
  /// the network of the device through [connectivity] and opens on the tab
  /// [mode].
  AccountCubit({
    required this._register,
    required this._login,
    required this._hasGuestProgress,
    required this._importGuestProgress,
    required this._connectivity,
    AccountMode mode = AccountMode.signIn,
  }) : super(AccountState(mode: mode));

  /// The field of each JSON pointer of the contract (`RegisterRequest`).
  static const _fields = {
    '/displayName': AccountField.displayName,
    '/email': AccountField.email,
    '/password': AccountField.password,
  };

  /// The field of each `409` code (RN-COM-109, D-03).
  static const _taken = {
    'display-name-taken': AccountField.displayName,
    'email-taken': AccountField.email,
  };

  final ICommandService<NewAccount, Profile> _register;
  final ICommandService<Credentials, Profile> _login;
  final ICommandService<CheckGuestProgress, bool> _hasGuestProgress;
  final ICommandService<ImportGuestProgress, GuestImport> _importGuestProgress;
  final IConnectivity _connectivity;
  StreamSubscription<bool>? _changes;

  /// Reads the network of the device and follows its changes.
  Future<void> load() async {
    final online = await _connectivity.isOnline();
    if (isClosed) return;
    emit(state.copyWith(online: online));
    _changes ??= _connectivity.changes.listen((online) {
      if (!isClosed) emit(state.copyWith(online: online));
    });
  }

  /// The player changes to the tab [mode], which starts without the errors
  /// of the other one. It does nothing while sending or once signed in.
  void choose(AccountMode mode) {
    if (state.sending || state.account != null || mode == state.mode) return;
    emit(AccountState(mode: mode, online: state.online));
  }

  /// The player sends the form that creates an account. It does nothing
  /// while it cannot be sent: without a network, while sending, or once
  /// signed in.
  Future<void> send({
    required String displayName,
    required String email,
    required String password,
  }) => _run(
    () => _register.execute(
      NewAccount(email: email, password: password, displayName: displayName),
    ),
  );

  /// The player signs in with [email] and [password]. It does nothing while
  /// it cannot be sent, as [send].
  Future<void> signIn({required String email, required String password}) =>
      _run(() => _login.execute(Credentials(email: email, password: password)));

  /// The player imports the guest's progress into the active account
  /// (API-06, RN-COM-83, RN-COM-88). Ignored unless the prompt is open
  /// and idle.
  Future<void> importGuestProgress() async {
    if (state.guestImport != GuestImportStep.asking) return;
    emit(_with(account: state.account, guestImport: GuestImportStep.importing));
    final result = await _importGuestProgress.execute(
      const ImportGuestProgress(),
    );
    if (isClosed) return;
    emit(switch (result) {
      Right() => _with(
        account: state.account,
        guestImport: GuestImportStep.none,
      ),
      Left(:final value) => _with(
        account: state.account,
        guestImport: GuestImportStep.asking,
        guestImportFailure: value,
      ),
    });
  }

  /// The player declines importing the guest's progress, leaving it intact
  /// on the guest profile (API-06, RN-COM-88).
  void skipGuestImport() {
    if (state.guestImport != GuestImportStep.asking) return;
    emit(_with(account: state.account, guestImport: GuestImportStep.none));
  }

  Future<void> _run(
    Future<Either<AppFailure, Profile>> Function() execute,
  ) async {
    if (!state.canSend) return;
    emit(AccountState(mode: state.mode, online: state.online, sending: true));
    final result = await execute();
    if (isClosed) return;
    if (result case Right(:final value)) {
      final hasGuest = await _hasGuestProgress.execute(
        const CheckGuestProgress(),
      );
      if (isClosed) return;
      emit(
        _with(
          account: value,
          guestImport: switch (hasGuest) {
            Right(value: true) => GuestImportStep.asking,
            _ => GuestImportStep.none,
          },
        ),
      );
      return;
    }
    emit(_after(result));
  }

  AccountState _after(Either<AppFailure, Profile> result) => switch (result) {
    Right(:final value) => _with(account: value),
    Left(value: ConflictFailure(:final code)) when _taken[code] != null =>
      _with(fieldErrors: {if (_taken[code] case final field?) field: code}),
    Left(value: ValidationFailure(:final fields))
        when fields.keys.any(_fields.containsKey) =>
      _with(
        fieldErrors: {
          for (final MapEntry(:key, :value) in fields.entries)
            if (_fields[key] case final field?) field: value,
        },
      ),
    Left(:final value) => _with(failure: value),
  };

  AccountState _with({
    Map<AccountField, String> fieldErrors = const {},
    AppFailure? failure,
    Profile? account,
    GuestImportStep guestImport = GuestImportStep.none,
    AppFailure? guestImportFailure,
  }) => AccountState(
    mode: state.mode,
    online: state.online,
    fieldErrors: fieldErrors,
    failure: failure,
    account: account,
    guestImport: guestImport,
    guestImportFailure: guestImportFailure,
  );

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
