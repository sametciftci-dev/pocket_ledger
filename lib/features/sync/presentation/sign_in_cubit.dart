import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../domain/auth_repository.dart';

enum SignInMode { signIn, signUp }

enum SignInStep {
  editing,
  submitting,

  /// Signed in; the page can close.
  done,

  /// Sign-up sent a confirmation email.
  confirmationSent,
}

final class SignInState extends Equatable {
  const SignInState({
    this.mode = SignInMode.signIn,
    this.step = SignInStep.editing,
    this.failure,
  });

  final SignInMode mode;
  final SignInStep step;
  final Failure? failure;

  @override
  List<Object?> get props => [mode, step, failure];
}

/// The sign-in and sign-up form.
class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this._auth) : super(const SignInState());

  final AuthRepository _auth;

  /// Supabase's default minimum; the server checks it too.
  static const minPasswordLength = 6;

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool isEmail(String value) => _email.hasMatch(value.trim());

  void switchMode() => emit(
    SignInState(
      mode: state.mode == SignInMode.signIn
          ? SignInMode.signUp
          : SignInMode.signIn,
    ),
  );

  Future<void> submit({required String email, required String password}) async {
    if (state.step == SignInStep.submitting) return;
    emit(SignInState(mode: state.mode, step: SignInStep.submitting));
    if (state.mode == SignInMode.signIn) {
      final result = await _auth.signIn(email: email, password: password);
      emit(switch (result) {
        Ok() => SignInState(mode: state.mode, step: SignInStep.done),
        Err(:final failure) => SignInState(mode: state.mode, failure: failure),
      });
    } else {
      final result = await _auth.signUp(email: email, password: password);
      emit(switch (result) {
        Ok(value: SignUpOutcome.signedIn) => SignInState(
          mode: state.mode,
          step: SignInStep.done,
        ),
        Ok(value: SignUpOutcome.confirmationSent) => const SignInState(
          step: SignInStep.confirmationSent,
        ),
        Err(:final failure) => SignInState(mode: state.mode, failure: failure),
      });
    }
  }
}
