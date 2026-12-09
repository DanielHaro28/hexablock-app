import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'account_state.dart';

/// The presenter of the screen that creates an account (API-01, ARQ-03 §4).
///
/// It holds no rules: the length of the password is checked by
/// `RegisterUseCase`, which answers `too-short` without sending anything
/// (D-52), and the rest by the API. It only sorts each failure out: the
/// code of a field goes next to that field (RN-COM-109), and anything else,
/// such as no connection or too many attempts (D-183), is shown once for
/// the whole form. Without a network the form cannot be sent and the
/// player goes on as a guest.
final class AccountCubit extends Cubit<AccountState> {
  /// A presenter over [register], already wrapped by its aspects, that
  /// follows the network of the device through [connectivity].
  AccountCubit({required this._register, required this._connectivity})
    : super(const AccountState());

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

  /// The player sends the form. It does nothing while it cannot be sent:
  /// without a network, while sending, or once the account exists.
  Future<void> send({
    required String displayName,
    required String email,
    required String password,
  }) async {
    if (!state.canSend) return;
    emit(AccountState(online: state.online, sending: true));
    final result = await _register.execute(
      NewAccount(email: email, password: password, displayName: displayName),
    );
    if (!isClosed) emit(_after(result));
  }

  AccountState _after(Either<AppFailure, Profile> result) => switch (result) {
    Right(:final value) => AccountState(online: state.online, account: value),
    Left(value: ConflictFailure(:final code)) when _taken[code] != null =>
      AccountState(
        online: state.online,
        fieldErrors: {if (_taken[code] case final field?) field: code},
      ),
    Left(value: ValidationFailure(:final fields))
        when fields.keys.any(_fields.containsKey) =>
      AccountState(
        online: state.online,
        fieldErrors: {
          for (final MapEntry(:key, :value) in fields.entries)
            if (_fields[key] case final field?) field: value,
        },
      ),
    Left(:final value) => AccountState(online: state.online, failure: value),
  };

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
