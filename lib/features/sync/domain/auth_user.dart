import 'package:equatable/equatable.dart';

/// The signed-in user, as far as the app needs to know.
final class AuthUser with Equatable {
  const AuthUser({required this.id, required this.email});

  /// The server's user id; the owner of every synced record.
  final String id;
  final String email;

  @override
  List<Object?> get props => [id, email];
}
