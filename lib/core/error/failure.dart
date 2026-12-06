import 'package:equatable/equatable.dart';

/// Why an operation did not succeed. The presentation layer turns each kind
/// into a translated message; nothing here is shown to the user directly.
sealed class Failure extends Equatable {
  const Failure();
}

/// The input breaks a rule, for example an empty account name.
final class ValidationFailure extends Failure {
  const ValidationFailure(this.issue);

  final ValidationIssue issue;

  @override
  List<Object?> get props => [issue];
}

/// What exactly was wrong with the input.
enum ValidationIssue {
  nameEmpty,
  nameTooLong,
  amountNotPositive,
  amountTooLarge,
  noteTooLong,
  unknownAccount,
  unknownCategory,
  categoryKindMismatch,
  currencyMismatch,
}

/// The record does not exist, or was deleted.
final class NotFoundFailure extends Failure {
  const NotFoundFailure(this.entity, this.id);

  final String entity;
  final String id;

  @override
  List<Object?> get props => [entity, id];
}

/// Reading or writing the local database failed. [cause] is kept for logs.
final class StorageFailure extends Failure {
  const StorageFailure(this.cause);

  final Object cause;

  @override
  List<Object?> get props => [cause];
}

/// A network request failed: no connection, a timeout or a bad response.
final class NetworkFailure extends Failure {
  const NetworkFailure({this.statusCode, this.cause});

  /// The HTTP status, if a response arrived.
  final int? statusCode;
  final Object? cause;

  @override
  List<Object?> get props => [statusCode, cause];
}

/// Signing in, signing up or a request that needs a signed-in user failed.
final class AuthFailure extends Failure {
  const AuthFailure(this.reason);

  final AuthFailureReason reason;

  @override
  List<Object?> get props => [reason];
}

/// Why an [AuthFailure] happened.
enum AuthFailureReason {
  /// Wrong email or password.
  invalidCredentials,

  /// The address has not been confirmed through the email link yet.
  emailNotConfirmed,

  /// An account with this email already exists.
  emailTaken,

  /// The server rejected the password as too weak.
  weakPassword,

  /// The email address is not valid.
  invalidEmail,

  /// The session ended; the user has to sign in again.
  sessionExpired,

  /// Any other answer from the auth server.
  unknown,
}
