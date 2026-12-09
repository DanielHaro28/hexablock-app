import 'dart:async';

import 'package:hexa_application/hexa_application.dart';

/// The accounts of the API, in memory for tests (D-56): it answers what the
/// test says and keeps the accounts it was asked to create or sign in.
final class FakeAuthGateway implements IAuthGateway {
  /// What `register` and `login` answer, if they do not fail.
  SignedIn? answer;

  /// What `register` and `login` throw instead of answering, as the real
  /// adapter does when the API refuses (D-39).
  AppException? failure;

  /// While not `null`, `register` and `login` wait for it before they
  /// answer, as an API that takes its time.
  Completer<void>? hold;

  final List<NewAccount> _registered = [];
  final List<Credentials> _signedIn = [];

  /// The accounts the API was asked to create, in order.
  List<NewAccount> get registered => List.unmodifiable(_registered);

  /// The credentials the API was asked to sign in with, in order.
  List<Credentials> get signedIn => List.unmodifiable(_signedIn);

  @override
  Future<SignedIn> register(NewAccount account) async {
    _registered.add(account);
    await hold?.future;
    return _answer();
  }

  @override
  Future<SignedIn> login(Credentials credentials) async {
    _signedIn.add(credentials);
    await hold?.future;
    return _answer();
  }

  SignedIn _answer() {
    if (failure case final failure?) throw failure;
    return answer ?? (throw StateError('Say what the API answers'));
  }
}
