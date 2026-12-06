import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../features/categories/domain/category.dart';
import '../../l10n/app_localizations.dart';
import '../design_system/design_system.dart';
import '../error/failure.dart';
import '../money/exchange_rates.dart';
import '../money/money.dart';
import '../time/local_date.dart';
import 'category_icons.dart';
import 'converted_total.dart';
import 'failure_message.dart';
import 'formatting.dart';

/// An amount in tabular figures. With [kind], income is green with a plus
/// and expenses are red with a minus.
class AmountText extends StatelessWidget {
  const AmountText(
    this.amount, {
    this.kind,
    this.style,
    this.approximate = false,
    super.key,
  });

  final Money amount;
  final EntryKind? kind;
  final TextStyle? style;

  /// Converted with exchange rates: prefixed with "≈" and read as
  /// "approx." by screen readers.
  final bool approximate;

  @override
  Widget build(BuildContext context) {
    final colors = context.ledgerColors;
    final signedAmount = kind == EntryKind.expense ? -amount : amount;
    final text = context.money.format(signedAmount, signed: kind != null);
    final base = style ?? Theme.of(context).textTheme.bodyLarge!;
    return Text(
      approximate ? '≈ $text' : text,
      semanticsLabel: approximate
          ? '${AppLocalizations.of(context).approx} $text'
          : text,
      style: base.tabular.copyWith(
        color: switch (kind) {
          EntryKind.income => colors.income,
          EntryKind.expense => colors.expense,
          null => base.color,
        },
      ),
    );
  }
}

/// A [ConvertedTotal] as [AmountText].
class TotalText extends StatelessWidget {
  const TotalText(this.total, {this.kind, this.style, super.key});

  final ConvertedTotal total;
  final EntryKind? kind;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => AmountText(
    total.amount,
    kind: kind,
    style: style,
    approximate: total.converted,
  );
}

/// The category's icon on its chart colour; a neutral one when there is
/// no category.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar(this.category, {this.size = Sizes.avatar, super.key});

  final Category? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = context.ledgerColors.categorical;
    final c = category;
    final color = c == null
        ? scheme.outline
        : palette[c.colorIndex % palette.length];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: Icon(CategoryIcons.of(c?.icon), size: size * 0.5, color: color),
      ),
    );
  }
}

/// "‹ December 2026 ›" with buttons for the months around it.
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    required this.month,
    required this.onChanged,
    this.latest,
    super.key,
  });

  final YearMonth month;
  final ValueChanged<YearMonth> onChanged;

  /// The last month that can be shown; the next button stops there.
  final YearMonth? latest;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canGoOn = latest == null || month.compareTo(latest!) < 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: l10n.previousMonth,
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onChanged(month.previous),
        ),
        Flexible(
          child: Semantics(
            liveRegion: true,
            child: Text(
              context.dates.month(month),
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.nextMonth,
          icon: const Icon(Icons.chevron_right),
          onPressed: canGoOn ? () => onChanged(month.next) : null,
        ),
      ],
    );
  }
}

/// A [ListTile] with an [amount] beside the title, or under it when the
/// text is so large (150% and up) that both would not fit in one row.
/// [trailingIcon], such as a chevron, stays at the end either way.
class AmountTile extends StatelessWidget {
  const AmountTile({
    required this.title,
    required this.amount,
    this.leading,
    this.subtitle,
    this.trailingIcon,
    this.contentPadding,
    this.onTap,
    super.key,
  });

  final Widget title;
  final Widget amount;
  final Widget? leading;
  final Widget? subtitle;
  final Widget? trailingIcon;
  final EdgeInsetsGeometry? contentPadding;
  final VoidCallback? onTap;

  /// Whether [textScaler] makes text so large that amounts go under titles.
  static bool stacks(TextScaler textScaler) => textScaler.scale(10) >= 15;

  @override
  Widget build(BuildContext context) {
    final stacked = stacks(MediaQuery.textScalerOf(context));
    final icon = trailingIcon == null
        ? null
        : ExcludeSemantics(child: trailingIcon);
    return ListTile(
      contentPadding: contentPadding,
      leading: leading,
      title: title,
      subtitle: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [?subtitle, amount],
            )
          : subtitle,
      trailing: stacked
          ? icon
          : icon == null
          ? amount
          : Row(mainAxisSize: MainAxisSize.min, children: [amount, icon]),
      onTap: onTap,
    );
  }
}

/// [start] and [end] in one row with [end] at the end, or one under the
/// other when text is large (as [AmountTile] decides).
class SideBySide extends StatelessWidget {
  const SideBySide({required this.start, required this.end, super.key});

  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) =>
      AmountTile.stacks(MediaQuery.textScalerOf(context))
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [start, end],
        )
      : Row(
          children: [
            Expanded(child: start),
            end,
          ],
        );
}

/// A titled card section.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.child,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.all(Space.lg),
    super.key,
  });

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            // Keeps the title in line with other cards when the content
            // runs edge to edge (padding without sides, as for list tiles).
            Padding(
              padding: EdgeInsets.only(
                left: math.max(0, Space.lg - padding.left),
                right: math.max(0, Space.lg - padding.right),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title!,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    // At large text sizes the action takes at most half the
                    // row and wraps, instead of pushing the row off screen.
                    if (trailing case final trailing?)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth / 2,
                        ),
                        child: trailing,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Space.md),
          ],
          child,
        ],
      ),
    ),
  );
}

/// Says which exchange rates totals use, or that some are missing.
class RatesNote extends StatelessWidget {
  const RatesNote({required this.rates, required this.missing, super.key});

  final ExchangeRates? rates;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final r = rates;
    final date = r == null
        ? null
        : context.dates.date(LocalDate.parseIso(r.date));
    final text = missing || r == null
        ? l10n.ratesMissing
        : r.isStale
        ? l10n.ratesStale(date!)
        : l10n.ratesFrom(date!);
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: context.ledgerColors.textMuted),
    );
  }
}

/// A progress bar for a budget: the warning colour from 80%, the expense
/// colour above 100%.
class BudgetBar extends StatelessWidget {
  const BudgetBar({required this.ratio, super.key});

  final double ratio;

  @override
  Widget build(BuildContext context) {
    final colors = context.ledgerColors;
    final scheme = Theme.of(context).colorScheme;
    final color = ratio > 1
        ? colors.expense
        : ratio >= 0.8
        ? colors.warning
        : scheme.primary;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.pill),
        child: LinearProgressIndicator(
          value: ratio.clamp(0, 1).toDouble(),
          minHeight: 8,
          color: color,
          backgroundColor: scheme.surfaceContainerHighest,
        ),
      ),
    );
  }
}

/// Shows [failure] as a snack bar.
void showFailure(BuildContext context, Failure failure) {
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Asks before deleting (or another step that loses data, named by
/// [confirmLabel]). Returns `true` if the user confirmed.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(confirmLabel ?? l10n.delete),
        ),
      ],
    ),
  );
  return result ?? false;
}
