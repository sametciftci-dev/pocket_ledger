import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'routes.dart';

/// The Accounts and Settings buttons in each tab's app bar.
class TopBarActions extends StatelessWidget {
  const TopBarActions({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l10n.openAccounts,
          icon: const Icon(Icons.account_balance_wallet_outlined),
          onPressed: () => context.push(Routes.accounts),
        ),
        IconButton(
          tooltip: l10n.openSettings,
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => context.push(Routes.settings),
        ),
      ],
    );
  }
}
