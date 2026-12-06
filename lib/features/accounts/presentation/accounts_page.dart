import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';

import '../../../l10n/app_localizations.dart';

/// Placeholder until stage 3 builds the screen.
class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountsTitle)),
      body: EmptyState(
        icon: Icons.account_balance_wallet_outlined,
        title: l10n.emptyAccountsTitle,
        message: l10n.emptyAccountsMessage,
      ),
    );
  }
}
