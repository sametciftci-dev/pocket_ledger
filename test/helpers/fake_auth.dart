import 'dart:async';

import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/features/sync/domain/auth_repository.dart';
import 'package:pocket_ledger/features/sync/domain/auth_user.dart';

/// Accounts in memory. [accounts] maps email to password; a new account
/// needs confirmation when [confirmSignUp] is set.
class FakeAuth implements AuthRepository {
  FakeAuth({this.user, Map<String, String>? accounts})
    : accounts = accounts ?? {};

  final Map<String, String> accounts;
  var confirmSignUp = false;

  /// Returned by the next sign-in or sign-up instead, then cleared.
  Failure? failNext;

  /// Completes sign-in and sign-up when set, to see the busy state.
  Completer<void>? hold;

  var signOutCalls = 0;

  /// Who is signed in.
  AuthUser? user;
  final _changes = StreamController<AuthUser?>.broadcast();

  static AuthUser userFor(String email) =>
      AuthUser(id: 'id-$email', email: email);

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> watchUser() async* {
    yield user;
    yield* _changes.stream;
  }

  /// Sets the user as if the session changed on its own.
  void emit(AuthUser? next) {
    user = next;
    _changes.add(next);
  }

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) async {
    await hold?.future;
    if (_takeFailure() case final f?) return Err(f);
    if (accounts[email] != password) {
      return const Err(AuthFailure(AuthFailureReason.invalidCredentials));
    }
    final user = userFor(email);
    emit(user);
    return Ok(user);
  }

  @override
  Future<Result<SignUpOutcome>> signUp({
    required String email,
    required String password,
  }) async {
    await hold?.future;
    if (_takeFailure() case final f?) return Err(f);
    if (accounts.containsKey(email)) {
      return const Err(AuthFailure(AuthFailureReason.emailTaken));
    }
    accounts[email] = password;
    if (confirmSignUp) return const Ok(SignUpOutcome.confirmationSent);
    emit(userFor(email));
    return const Ok(SignUpOutcome.signedIn);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    emit(null);
  }

  Failure? _takeFailure() {
    final f = failNext;
    failNext = null;
    return f;
  }

  Future<void> dispose() => _changes.close();
}
