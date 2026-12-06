import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/features/sync/presentation/sign_in_cubit.dart';

import '../../../helpers/fake_auth.dart';

void main() {
  late FakeAuth auth;

  setUp(() => auth = FakeAuth(accounts: {'ada@example.com': 'secret1'}));
  tearDown(() => auth.dispose());

  const submitting = SignInState(step: SignInStep.submitting);
  const signUp = SignInState(mode: SignInMode.signUp);

  test('checks the email address', () {
    expect(SignInCubit.isEmail(' ada@example.com '), isTrue);
    expect(SignInCubit.isEmail('ada@example'), isFalse);
    expect(SignInCubit.isEmail('ada example.com'), isFalse);
    expect(SignInCubit.isEmail(''), isFalse);
  });

  blocTest<SignInCubit, SignInState>(
    'signs in',
    build: () => SignInCubit(auth),
    act: (c) => c.submit(email: 'ada@example.com', password: 'secret1'),
    expect: () => [submitting, const SignInState(step: SignInStep.done)],
    verify: (_) => expect(auth.currentUser?.email, 'ada@example.com'),
  );

  blocTest<SignInCubit, SignInState>(
    'shows why signing in failed and lets the user try again',
    build: () => SignInCubit(auth),
    act: (c) => c.submit(email: 'ada@example.com', password: 'wrong'),
    expect: () => [
      submitting,
      const SignInState(
        failure: AuthFailure(AuthFailureReason.invalidCredentials),
      ),
    ],
  );

  blocTest<SignInCubit, SignInState>(
    'passes on a network failure',
    build: () => SignInCubit(auth),
    act: (c) {
      auth.failNext = const NetworkFailure();
      return c.submit(email: 'ada@example.com', password: 'secret1');
    },
    expect: () => [submitting, const SignInState(failure: NetworkFailure())],
  );

  blocTest<SignInCubit, SignInState>(
    'switches between signing in and signing up, clearing the failure',
    build: () => SignInCubit(auth),
    seed: () => const SignInState(failure: NetworkFailure()),
    act: (c) => c
      ..switchMode()
      ..switchMode(),
    expect: () => [signUp, const SignInState()],
  );

  blocTest<SignInCubit, SignInState>(
    'signs up and is signed in',
    build: () => SignInCubit(auth),
    seed: () => signUp,
    act: (c) => c.submit(email: 'bob@example.com', password: 'secret2'),
    expect: () => [
      const SignInState(mode: SignInMode.signUp, step: SignInStep.submitting),
      const SignInState(mode: SignInMode.signUp, step: SignInStep.done),
    ],
  );

  blocTest<SignInCubit, SignInState>(
    'after a sign-up that needs confirmation, goes back to signing in',
    build: () => SignInCubit(auth..confirmSignUp = true),
    seed: () => signUp,
    act: (c) => c.submit(email: 'bob@example.com', password: 'secret2'),
    expect: () => [
      const SignInState(mode: SignInMode.signUp, step: SignInStep.submitting),
      const SignInState(step: SignInStep.confirmationSent),
    ],
    verify: (_) => expect(auth.currentUser, isNull),
  );

  blocTest<SignInCubit, SignInState>(
    'a taken address stays in sign-up mode with the failure',
    build: () => SignInCubit(auth),
    seed: () => signUp,
    act: (c) => c.submit(email: 'ada@example.com', password: 'secret2'),
    expect: () => [
      const SignInState(mode: SignInMode.signUp, step: SignInStep.submitting),
      const SignInState(
        mode: SignInMode.signUp,
        failure: AuthFailure(AuthFailureReason.emailTaken),
      ),
    ],
  );

  test('ignores a second submit while the first is running', () async {
    final cubit = SignInCubit(auth);
    addTearDown(cubit.close);
    final first = cubit.submit(email: 'ada@example.com', password: 'secret1');
    await cubit.submit(email: 'ada@example.com', password: 'wrong');
    await first;
    expect(cubit.state.step, SignInStep.done);
  });
}
