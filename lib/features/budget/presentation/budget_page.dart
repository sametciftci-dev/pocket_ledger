import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/bloc_factory.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/format/money_format.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/presentation/formatting.dart';
import '../../../core/presentation/main_currency_listener.dart';
import '../../../core/presentation/widgets.dart';
import '../../../core/router/top_bar_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/budget_progress.dart';
import 'budget_cubit.dart';
import 'categories_page.dart';

/// The month's limits per expense category and how much is used.
class BudgetPage extends StatelessWidget {
  const BudgetPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        context.read<BlocFactory>().budget(context.mainCurrency)..start(),
    child: Builder(
      builder: (context) => MainCurrencyListener(
        onChanged: context.read<BudgetCubit>().setMainCurrency,
        child: const _BudgetView(),
      ),
    ),
  );
}

class _BudgetView extends StatelessWidget {
  const _BudgetView();

  Future<void> _copy(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final result = await context.read<BudgetCubit>().copyFromPreviousMonth();
    if (!context.mounted) return;
    switch (result) {
      case Ok(:final value):
        showMessage(context, l10n.copiedLimits(value));
      case Err(:final failure):
        showFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BudgetCubit>();
    final state = context.watch<BudgetCubit>().state;
    final overview = state.overview;
    final limited = overview?.items.where((i) => i.limit != null).toList();
    final unlimited = overview?.items.where((i) => i.limit == null).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navBudget),
        actions: [
          IconButton(
            tooltip: l10n.manageCategories,
            icon: const Icon(Icons.category_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BlocProvider.value(
                  value: cubit,
                  child: const CategoriesPage(),
                ),
              ),
            ),
          ),
          const TopBarActions(),
        ],
      ),
      body: PageBody(
        child: Column(
          children: [
            MonthSwitcher(month: state.month, onChanged: cubit.showMonth),
            Expanded(
              child: overview == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        Space.lg,
                        0,
                        Space.lg,
                        Space.xxl,
                      ),
                      children: [
                        if (overview.hasLimits)
                          _TotalCard(overview)
                        else
                          _NoLimitsCard(onCopy: () => _copy(context)),
                        if (limited!.isNotEmpty) ...[
                          const SizedBox(height: Space.md),
                          Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (final item in limited) _LimitTile(item),
                              ],
                            ),
                          ),
                        ],
                        if (unlimited!.isNotEmpty) ...[
                          const SizedBox(height: Space.xl),
                          Padding(
                            padding: const EdgeInsets.only(
                              left: Space.xs,
                              bottom: Space.sm,
                            ),
                            child: Semantics(
                              header: true,
                              child: Text(
                                l10n.budgetWithoutLimit,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                          ),
                          Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (final item in unlimited) _LimitTile(item),
                              ],
                            ),
                          ),
                        ],
                        if (overview.hasLimits) ...[
                          const SizedBox(height: Space.md),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: () => _copy(context),
                              icon: const Icon(Icons.content_copy_outlined),
                              label: Text(l10n.copyLastMonth),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard(this.overview);

  final BudgetOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final money = context.money;
    final text = Theme.of(context).textTheme;
    final limit = overview.totalLimit.amount;
    final spent = overview.totalSpent.amount;
    final left = limit - spent;
    return SectionCard(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.budgetTotal,
              style: text.bodyMedium?.copyWith(
                color: context.ledgerColors.textMuted,
              ),
            ),
            const SizedBox(height: Space.xs),
            Text(
              left.isNegative
                  ? l10n.budgetOver(money.format(-left))
                  : l10n.budgetLeft(money.format(left)),
              style: text.headlineSmall?.tabular.copyWith(
                color: left.isNegative ? context.ledgerColors.expense : null,
              ),
            ),
            const SizedBox(height: Space.md),
            BudgetBar(ratio: overview.ratio),
            const SizedBox(height: Space.sm),
            Text(
              l10n.budgetSpentOf(money.format(spent), money.format(limit)),
              style: text.bodySmall?.tabular.copyWith(
                color: context.ledgerColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoLimitsCard extends StatelessWidget {
  const _NoLimitsCard({required this.onCopy});

  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      title: l10n.emptyBudgetTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.emptyBudgetMessage),
          const SizedBox(height: Space.md),
          OutlinedButton.icon(
            onPressed: onCopy,
            icon: const Icon(Icons.content_copy_outlined),
            label: Text(l10n.copyLastMonth),
          ),
        ],
      ),
    );
  }
}

class _LimitTile extends StatelessWidget {
  const _LimitTile(this.item);

  final BudgetProgress item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final money = context.money;
    final colors = context.ledgerColors;
    final muted = Theme.of(context).textTheme.bodySmall?.tabular
        .copyWith(color: colors.textMuted);
    final limit = item.limit;
    final left = item.left;

    return InkWell(
      onTap: () => showLimitDialog(context, item),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
        ),
        child: MergeSemantics(
          child: Row(
            children: [
              CategoryAvatar(item.category),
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
                        if (limit != null)
                          Text(
                            l10n.budgetSpentOf(
                              money.format(item.spent.amount),
                              money.format(limit),
                            ),
                            style: muted,
                          )
                        else
                          Text(
                            l10n.budgetSpent(money.format(item.spent.amount)),
                            style: muted,
                          ),
                      ],
                    ),
                    if (limit != null && left != null) ...[
                      const SizedBox(height: Space.sm),
                      BudgetBar(ratio: item.ratio),
                      const SizedBox(height: Space.xs),
                      Text(
                        item.isOver
                            ? '${l10n.budgetLimitOver} · ${l10n.budgetOver(money.format(-left))}'
                            : item.isWarning
                            ? '${l10n.budgetLimitWarning} · ${l10n.budgetLeft(money.format(left))}'
                            : l10n.budgetLeft(money.format(left)),
                        style: muted?.copyWith(
                          color: item.isOver
                              ? colors.expense
                              : item.isWarning
                              ? colors.warning
                              : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sets, changes or removes the limit of [item]'s category this month.
Future<void> showLimitDialog(BuildContext context, BudgetProgress item) {
  final cubit = context.read<BudgetCubit>();
  return showDialog<void>(
    context: context,
    builder: (_) => _LimitDialog(
      item: item,
      cubit: cubit,
      onFailure: (f) {
        if (context.mounted) showFailure(context, f);
      },
    ),
  );
}

/// Owns its text controller, so the controller lives until the dialog's
/// closing animation has finished.
class _LimitDialog extends StatefulWidget {
  const _LimitDialog({
    required this.item,
    required this.cubit,
    required this.onFailure,
  });

  final BudgetProgress item;
  final BudgetCubit cubit;
  final void Function(Failure) onFailure;

  @override
  State<_LimitDialog> createState() => _LimitDialogState();
}

class _LimitDialogState extends State<_LimitDialog> {
  late final Currency _currency =
      widget.item.limit?.currency ?? widget.cubit.state.mainCurrency;
  final _controller = TextEditingController();
  var _invalid = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final limit = widget.item.limit;
    if (limit != null && _controller.text.isEmpty) {
      _controller.text = editableAmount(limit, context.localeName);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _remove() async {
    Navigator.pop(context);
    final f = await widget.cubit.removeLimit(widget.item.category.id);
    if (f != null) widget.onFailure(f);
  }

  Future<void> _save() async {
    final minor = parseAmount(_controller.text, _currency);
    if (minor == null || minor <= 0) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context);
    final f = await widget.cubit.setLimit(
      widget.item.category.id,
      Money(minor, _currency),
    );
    if (f != null) widget.onFailure(f);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.limitFor(widget.item.category.name)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s]')),
        ],
        decoration: InputDecoration(
          labelText: l10n.limitAmount,
          suffixText: context.money.symbol(_currency),
          errorText: _invalid ? l10n.errAmountNotPositive : null,
        ),
      ),
      actions: [
        if (widget.item.limit != null)
          TextButton(onPressed: _remove, child: Text(l10n.removeLimit)),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
