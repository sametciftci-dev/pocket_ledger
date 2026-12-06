import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/presentation/formatting.dart';
import '../../../core/presentation/widgets.dart';
import '../../../core/router/routes.dart';
import '../../../l10n/app_localizations.dart';
import 'sync_bloc.dart';

/// The sync part of Settings: sign in, or the account, how sync stands,
/// "Sync now" and sign out. Needs a [SyncBloc] above it.
class SyncSection extends StatelessWidget {
  const SyncSection({super.key});

  @override
  Widget build(BuildContext context) => BlocListener<SyncBloc, SyncStatus>(
    // Sync-first ended and the user is still signed in.
    listenWhen: (a, b) => a.signingOut && !b.signingOut && b.user != null,
    listener: (context, _) => showMessage(
      context,
      AppLocalizations.of(context).syncSignOutSyncFailed,
    ),
    child: const _SyncSectionBody(),
  );
}

class _SyncSectionBody extends StatelessWidget {
  const _SyncSectionBody();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = context.watch<SyncBloc>().state;
    final user = status.user;
    final theme = Theme.of(context);

    if (user == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.syncSignedOutTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: Space.xs),
          Text(l10n.syncSignedOutMessage),
          const SizedBox(height: Space.md),
          FilledButton(
            onPressed: () => context.push(Routes.signIn),
            child: Text(l10n.syncSignIn),
          ),
        ],
      );
    }

    final syncing = status.phase == SyncPhase.syncing || status.signingOut;
    final (icon, text, isProblem) = switch (status.phase) {
      SyncPhase.syncing => (Icons.sync, l10n.syncStatusSyncing, false),
      SyncPhase.offline => (Icons.cloud_off, l10n.syncStatusOffline, true),
      SyncPhase.rejected => (
        Icons.error_outline,
        l10n.syncStatusRejected,
        true,
      ),
      SyncPhase.signInAgain => (
        Icons.lock_clock_outlined,
        l10n.syncStatusSignInAgain,
        true,
      ),
      SyncPhase.idle || SyncPhase.signedOut => (
        Icons.cloud_done_outlined,
        switch (status.lastSyncedAt) {
          final at? => l10n.syncStatusLast(context.dates.dateTime(at)),
          null => l10n.syncStatusNever,
        },
        false,
      ),
    };
    final muted = theme.textTheme.bodySmall;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.syncSignedInAs(user.email)),
        const SizedBox(height: Space.md),
        Semantics(
          liveRegion: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 20,
                color: isProblem
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
              const SizedBox(width: Space.sm),
              Expanded(child: Text(text)),
            ],
          ),
        ),
        const SizedBox(height: Space.sm),
        Text(l10n.syncPending(status.pending), style: muted),
        if (status.conflicts > 0) ...[
          const SizedBox(height: Space.xs),
          Text(l10n.syncConflicts(status.conflicts), style: muted),
        ],
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            if (status.phase == SyncPhase.signInAgain)
              FilledButton(
                onPressed: () => context.push(Routes.signIn),
                child: Text(l10n.syncSignIn),
              )
            else
              FilledButton.tonal(
                onPressed: syncing
                    ? null
                    : () => context.read<SyncBloc>().add(const SyncRequested()),
                child: Text(l10n.syncNow),
              ),
            TextButton(
              onPressed: status.signingOut
                  ? null
                  : () => _signOut(context, status.pending),
              child: Text(l10n.syncSignOut),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _signOut(BuildContext context, int pending) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<SyncBloc>();
    if (pending == 0) {
      final confirmed = await confirmDelete(
        context,
        title: l10n.syncSignOutTitle,
        message: l10n.syncSignOutMessage,
        confirmLabel: l10n.syncSignOut,
      );
      if (confirmed) bloc.add(const SignOutRequested());
      return;
    }
    // Changes are waiting: offer to send them first.
    final choice = await showDialog<_SignOutChoice>(
      context: context,
      builder: (context) => AlertDialog(
        // Three actions and two paragraphs need to scroll at large text.
        scrollable: true,
        title: Text(l10n.syncSignOutTitle),
        content: Text(
          '${l10n.syncSignOutMessage}\n\n${l10n.syncSignOutPending(pending)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _SignOutChoice.anyway),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(l10n.syncSignOutAnyway),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _SignOutChoice.syncFirst),
            child: Text(l10n.syncSignOutSyncFirst),
          ),
        ],
      ),
    );
    switch (choice) {
      case _SignOutChoice.syncFirst:
        bloc.add(const SignOutRequested(syncFirst: true));
      case _SignOutChoice.anyway:
        bloc.add(const SignOutRequested());
      case null:
        break;
    }
  }
}

enum _SignOutChoice { syncFirst, anyway }
