import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/presentation/formatting.dart';
import '../../../../core/presentation/widgets.dart';
import '../../../../core/router/routes.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/transaction_item.dart';

/// One transaction: category, note or category name, account, amount.
/// Opens the editor when tapped.
class TransactionTile extends StatelessWidget {
  const TransactionTile(this.item, {this.showDate = false, super.key});

  final TransactionItem item;

  /// Adds the date to the subtitle, for lists not grouped by day.
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = item.transaction;
    final categoryName = item.category?.name ?? l10n.uncategorized;
    final title = t.note.isEmpty ? categoryName : t.note;
    final subtitle = [
      if (t.note.isNotEmpty) categoryName,
      ?item.account?.name,
      if (showDate) context.dates.day(t.date),
    ].join(' · ');
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
      leading: CategoryAvatar(item.category),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.ledgerColors.textMuted),
            ),
      trailing: AmountText(t.amount, kind: t.kind),
      onTap: () => context.push(Routes.transaction(t.id)),
    );
  }
}
