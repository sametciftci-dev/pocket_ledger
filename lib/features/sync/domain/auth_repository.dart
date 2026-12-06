import '../../../core/error/result.dart';
import 'auth_user.dart';

/// What signing up led to.
enum SignUpOutcome {
  /// The account exists and the user is signed in.
  signedIn,

  /// The server sent a confirmation email; the user signs in after
  /// following the link.
  confirmationSent,
}

/// Email and password accounts on the sync server.
///
/// The session is kept by the platform between app starts; [currentUser]
/// is known without a network request.
abstract interface class AuthRepository {
  AuthUser? get currentUser;

  /// The current user, then every change (sign-in, sign-out, an expired
  /// session).
  Stream<AuthUser?> watchUser();

  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  });

  Future<Result<SignUpOutcome>> signUp({
    required String email,
    required String password,
  });

  Future<void> signOut();
}
