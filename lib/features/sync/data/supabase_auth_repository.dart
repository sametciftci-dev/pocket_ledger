import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// [AuthRepository] with Supabase Auth, email and password.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth);

  final GoTrueClient _auth;

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Stream<AuthUser?> watchUser() async* {
    yield currentUser;
    yield* _auth.onAuthStateChange
        .map((state) => _toUser(state.session?.user))
        .distinct();
  }

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) => _guard(() async {
    final response = await _auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return Ok(_toUser(response.user)!);
  });

  @override
  Future<Result<SignUpOutcome>> signUp({
    required String email,
    required String password,
  }) => _guard(() async {
    final response = await _auth.signUp(
      email: email.trim(),
      password: password,
    );
    // Without a session the project asks for email confirmation first.
    return Ok(
      response.session == null
          ? SignUpOutcome.confirmationSent
          : SignUpOutcome.signedIn,
    );
  });

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } on AuthException {
      // Signing out locally cannot fail in a way the user can fix; the
      // local session is removed either way.
    }
  }

  static AuthUser? _toUser(User? user) =>
      user == null ? null : AuthUser(id: user.id, email: user.email ?? '');

  static Future<Result<T>> _guard<T>(Future<Result<T>> Function() body) async {
    try {
      return await body();
    } on AuthRetryableFetchException catch (e) {
      return Err(NetworkFailure(cause: e));
    } on AuthWeakPasswordException {
      return const Err(AuthFailure(AuthFailureReason.weakPassword));
    } on AuthException catch (e) {
      return Err(AuthFailure(reasonOf(e.code)));
    }
  }

  /// The [AuthFailureReason] for a Supabase Auth error code. See
  /// https://supabase.com/docs/guides/auth/debugging/error-codes
  static AuthFailureReason reasonOf(String? code) => switch (code) {
    'invalid_credentials' => AuthFailureReason.invalidCredentials,
    'email_not_confirmed' => AuthFailureReason.emailNotConfirmed,
    'user_already_exists' || 'email_exists' => AuthFailureReason.emailTaken,
    'weak_password' => AuthFailureReason.weakPassword,
    'email_address_invalid' ||
    'validation_failed' => AuthFailureReason.invalidEmail,
    'session_expired' ||
    'session_not_found' ||
    'refresh_token_not_found' => AuthFailureReason.sessionExpired,
    _ => AuthFailureReason.unknown,
  };
}
