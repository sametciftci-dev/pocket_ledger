import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/di/bloc_factory.dart';
import '../../../core/presentation/formatting.dart';
import '../../../core/presentation/main_currency_listener.dart';
import '../../../core/presentation/widgets.dart';
import '../../../core/router/routes.dart';
import '../../../core/router/top_bar_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../budget/domain/budget_progress.dart';
import '../../categories/domain/category.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import 'overview_cubit.dart';

/// The month at a glance.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        context.read<BlocFactory>().overview(context.mainCurrency)..start(),
    child: Builder(
      builder: (context) => MainCurrencyListener(
        onChanged: context.read<OverviewCubit>().setMainCurrency,
        child: const _OverviewView(),
      ),
    ),
  );
}

class _OverviewView extends StatelessWidget {
  const _OverviewView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final demo = context.read<AppConfig>().isDemoMode;
    final state = context.watch<OverviewCubit>().state;
    final empty =
        !state.loading && state.accountCount == 0 && state.recent.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navOverview),
        actions: const [TopBarActions()],
      ),
      floatingActionButton: state.accountCount == 0
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push(Routes.newTransaction),
              icon: const Icon(Icons.add),
              label: Text(l10n.addTransaction),
            ),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : empty
          ? Column(
              children: [
                if (demo) const DemoModeBanner(),
                Expanded(
                  child: EmptyState(
                    icon: Icons.space_dashboard_outlined,
                    title: l10n.emptyOverviewTitle,
                    message: l10n.emptyOverviewMessage,
                    action: FilledButton.icon(
                      onPressed: () => context.push(Routes.accounts),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.addAccount),
                    ),
                  ),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                if (demo) const DemoModeBanner(),
                PageBody(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _MonthCard(state),
                        const SizedBox(height: Space.md),
                        _BalanceCard(state),
                        if (state.budget?.hasLimits ?? false) ...[
                          const SizedBox(height: Space.md),
                          _BudgetCard(state.budget!),
                        ],
                        const SizedBox(height: Space.md),
                        _RecentCard(state),
                        if (state.usesRates) ...[
                          const SizedBox(height: Space.md),
                          RatesNote(
                            rates: state.rates,
                            missing: [
                              state.income,
                              state.expense,
                              state.balance,
                            ].any((t) => t?.missing ?? false),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard(this.state);

  final OverviewState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final muted = context.ledgerColors.textMuted;
    final approx = [
      state.income,
      state.expense,
    ].any((t) => t?.converted ?? false);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.dates.month(state.month),
            style: text.labelLarge?.copyWith(color: muted),
          ),
          const SizedBox(height: Space.xs),
          Text(l10n.overviewNet, style: text.bodyMedium),
          if (state.net case final net?)
            AmountText(net, style: text.displaySmall, approximate: approx),
          const SizedBox(height: Space.lg),
          Row(
            children: [
              Expanded(
                child: _Figure(
                  label: l10n.overviewIncome,
                  child: TotalText(state.income!, kind: EntryKind.income),
                ),
              ),
              Expanded(
                child: _Figure(
                  label: l10n.overviewSpending,
                  child: TotalText(state.expense!, kind: EntryKind.expense),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.ledgerColors.textMuted),
        ),
        const SizedBox(height: Space.xxs),
        child,
      ],
    ),
  );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard(this.state);

  final OverviewState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.xs,
        ),
        leading: const Icon(Icons.account_balance_wallet_outlined),
        title: Text(l10n.overviewBalance),
        subtitle: Text(l10n.overviewAccountCount(state.accountCount)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TotalText(state.balance!, style: text.titleMedium),
            const ExcludeSemantics(child: Icon(Icons.chevron_right)),
          ],
        ),
        onTap: () => context.push(Routes.accounts),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard(this.budget);

  final BudgetOverview budget;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final money = context.money;
    final limit = budget.totalLimit.amount;
    final spent = budget.totalSpent.amount;
    final left = limit - spent;
    final top = budget.items.where((i) => i.limit != null).take(3);
    return SectionCard(
      title: l10n.overviewBudget,
      trailing: TextButton(
        onPressed: () => context.go(Routes.budget),
        child: Text(l10n.seeAll),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.budgetSpentOf(
                          money.format(spent),
                          money.format(limit),
                        ),
                      ),
                    ),
                    Text(
                      left.isNegative
                          ? l10n.budgetOver(money.format(-left))
                          : l10n.budgetLeft(money.format(left)),
                      style: TextStyle(
                        color: left.isNegative
                            ? context.ledgerColors.expense
                            : context.ledgerColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.sm),
                BudgetBar(ratio: budget.ratio),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          for (final item in top) _BudgetRow(item),
        ],
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow(this.item);

  final BudgetProgress item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final money = context.money;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            CategoryAvatar(item.category, size: 32),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        l10n.budgetSpentOf(
                          money.format(item.spent.amount),
                          money.format(item.limit!),
                        ),
                        style: Theme.of(context).textTheme.bodySmall?.tabular
                            .copyWith(color: context.ledgerColors.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.xs),
                  BudgetBar(ratio: item.ratio),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard(this.state);

  final OverviewState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      title: l10n.overviewRecent,
      trailing: TextButton(
        onPressed: () => context.go(Routes.transactions),
        child: Text(l10n.seeAll),
      ),
      padding: const EdgeInsets.only(top: Space.lg, bottom: Space.sm),
      child: state.recent.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Text(l10n.overviewNoRecent),
            )
          : Column(
              children: [
                for (final item in state.recent)
                  TransactionTile(item, showDate: true),
              ],
            ),
    );
  }
}

/// Tells the user that nothing is synced in demo mode.
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PageBody(
      child: Container(
        margin: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
        ),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.cloud_off_outlined,
                size: Sizes.iconSm,
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Text(
                AppLocalizations.of(context).demoModeBanner,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
