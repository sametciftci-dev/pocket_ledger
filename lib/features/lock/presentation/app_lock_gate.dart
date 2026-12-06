import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/device_auth.dart';
import 'app_lock_cubit.dart';

/// Puts the lock screen over the app while it is locked, and a plain cover
/// while it is inactive. The app below stays built, so it comes back where
/// the user left it, but it cannot be seen, tapped, focused or read by a
/// screen reader.
class AppLockGate extends StatefulWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: context.read<AppLockCubit>().lifecycleChanged,
    );
    // Locked at start: ask right away.
    if (context.read<AppLockCubit>().state.locked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _unlock() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    context.read<AppLockCubit>().unlock(
      reason: l10n.lockReason,
      title: l10n.lockTitle,
      cancelLabel: l10n.cancel,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockCubit>().state;
    final hidden = lock.locked || lock.obscured;
    return BlocListener<AppLockCubit, AppLockState>(
      // Locked again after a while in the background: ask once the app is
      // in front. After a cancel the user taps Unlock.
      listenWhen: (a, b) =>
          b.locked && !b.obscured && !b.unlocking && (!a.locked || a.obscured),
      listener: (context, _) => _unlock(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            excluding: hidden,
            child: ExcludeFocus(
              excluding: hidden,
              child: IgnorePointer(ignoring: hidden, child: widget.child),
            ),
          ),
          if (lock.locked)
            _LockScreen(state: lock, onUnlock: _unlock)
          else if (lock.obscured)
            const _Cover(),
        ],
      ),
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.state, required this.onUnlock});

  final AppLockState state;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final message = switch (state.lastResult) {
      UnlockResult.failed => l10n.lockFailed,
      UnlockResult.lockedOut => l10n.lockLockedOut,
      _ => null,
    };
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: Space.lg),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.lockTitle,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: Space.md),
                  Semantics(
                    liveRegion: true,
                    child: Text(message, textAlign: TextAlign.center),
                  ),
                ],
                const SizedBox(height: Space.xl),
                FilledButton.icon(
                  onPressed: state.unlocking ? null : onUnlock,
                  icon: const Icon(Icons.fingerprint),
                  label: Text(l10n.lockUnlock),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown in the app switcher instead of the user's amounts.
class _Cover extends StatelessWidget {
  const _Cover();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surface,
    child: Center(
      child: Icon(
        Icons.lock_outline,
        size: 48,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}
