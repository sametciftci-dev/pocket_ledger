import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/router/top_bar_actions.dart';
import '../../../l10n/app_localizations.dart';

/// Placeholder until stage 3 builds the screen.
class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navTransactions),
        actions: const [TopBarActions()],
      ),
      body: EmptyState(
        icon: Icons.receipt_long_outlined,
        title: l10n.emptyTransactionsTitle,
        message: l10n.emptyTransactionsMessage,
      ),
    );
  }
}
