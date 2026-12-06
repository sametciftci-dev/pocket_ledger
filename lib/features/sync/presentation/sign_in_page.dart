import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/bloc_factory.dart';
import '../../../core/presentation/failure_message.dart';
import '../../../l10n/app_localizations.dart';
import 'sign_in_cubit.dart';

/// Sign in or create an account for sync, with email and password.
class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => context.read<BlocFactory>().signIn()!,
    child: const _SignInView(),
  );
}

class _SignInView extends StatefulWidget {
  const _SignInView();

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _showErrors = false;
  var _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit(SignInCubit cubit) {
    setState(() => _showErrors = true);
    if (_emailError(AppLocalizations.of(context)) != null ||
        _passwordError(AppLocalizations.of(context)) != null) {
      return;
    }
    TextInput.finishAutofillContext();
    cubit.submit(email: _email.text, password: _password.text);
  }

  String? _emailError(AppLocalizations l10n) =>
      _showErrors && !SignInCubit.isEmail(_email.text)
      ? l10n.errAuthInvalidEmail
      : null;

  String? _passwordError(AppLocalizations l10n) =>
      _showErrors && _password.text.length < SignInCubit.minPasswordLength
      ? l10n.authPasswordTooShort(SignInCubit.minPasswordLength)
      : null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SignInCubit>();
    final state = context.watch<SignInCubit>().state;
    final signUp = state.mode == SignInMode.signUp;
    final busy = state.step == SignInStep.submitting;
    final title = signUp ? l10n.authSignUpTitle : l10n.syncSignIn;

    return BlocListener<SignInCubit, SignInState>(
      listenWhen: (a, b) => a.step != b.step,
      listener: (context, state) {
        if (state.step == SignInStep.done) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          children: [
            PageBody(
              child: Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.step == SignInStep.confirmationSent) ...[
                        _Notice(
                          icon: Icons.mark_email_read_outlined,
                          text: l10n.authConfirmationSent,
                        ),
                        const SizedBox(height: Space.lg),
                      ],
                      TextField(
                        controller: _email,
                        enabled: !busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        decoration: InputDecoration(
                          labelText: l10n.authEmail,
                          errorText: _emailError(l10n),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: Space.md),
                      TextField(
                        controller: _password,
                        enabled: !busy,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: [
                          if (signUp)
                            AutofillHints.newPassword
                          else
                            AutofillHints.password,
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.authPassword,
                          errorText: _passwordError(l10n),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? l10n.authShowPassword
                                : l10n.authHidePassword,
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _submit(cubit),
                      ),
                      if (state.failure case final failure?) ...[
                        const SizedBox(height: Space.md),
                        Text(
                          failureMessage(l10n, failure),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: Space.lg),
                      FilledButton(
                        onPressed: busy ? null : () => _submit(cubit),
                        child: busy
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(title),
                      ),
                      const SizedBox(height: Space.sm),
                      TextButton(
                        onPressed: busy ? null : cubit.switchMode,
                        child: Text(
                          signUp ? l10n.authToSignIn : l10n.authToSignUp,
                        ),
                      ),
                      const SizedBox(height: Space.lg),
                      Text(
                        l10n.authLocalDataNote,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Row(
            children: [
              Icon(icon, color: scheme.onSecondaryContainer),
              const SizedBox(width: Space.md),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(color: scheme.onSecondaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
