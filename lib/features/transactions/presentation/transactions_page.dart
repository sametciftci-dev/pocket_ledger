import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/bloc_factory.dart';
import '../../../core/money/money.dart';
import '../../../core/presentation/formatting.dart';
import '../../../core/presentation/widgets.dart';
import '../../../core/router/routes.dart';
import '../../../core/router/top_bar_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/domain/category.dart';
import 'transactions_bloc.dart';
import 'widgets/transaction_tile.dart';

/// All transactions of a month, grouped by day, with search and filters.
class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        context.read<BlocFactory>().transactionList()
          ..add(const TransactionsStarted()),
    child: const _TransactionsView(),
  );
}

class _TransactionsView extends StatelessWidget {
  const _TransactionsView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocListener<TransactionsBloc, TransactionsState>(
      listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
      listener: (context, state) => showFailure(context, state.failure!),
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.navTransactions),
          actions: const [TopBarActions()],
        ),
        floatingActionButton: FloatingActionButton(
          tooltip: l10n.addTransaction,
          onPressed: () => context.push(Routes.newTransaction),
          child: const Icon(Icons.add),
        ),
        body: const PageBody(
          child: Column(
            children: [
              _Header(),
              Expanded(child: _List()),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatefulWidget {
  const _Header();

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<TransactionsBloc>();
    final state = context.watch<TransactionsBloc>().state;
    final kind = state.filter.kind;
    final today = context.today.yearMonth;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MonthSwitcher(
            month: state.month,
            latest: today,
            onChanged: (m) => bloc.add(MonthChanged(m)),
          ),
          SearchBar(
            controller: _search,
            hintText: l10n.searchHint,
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            trailing: [
              if (_search.text.isNotEmpty)
                IconButton(
                  tooltip: MaterialLocalizations.of(context)
                      .deleteButtonTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _search.clear();
                    bloc.add(const SearchChanged(''));
                    setState(() {});
                  },
                ),
            ],
            onChanged: (q) {
              bloc.add(SearchChanged(q));
              setState(() {});
            },
          ),
          const SizedBox(height: Space.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (value, label) in [
                  (null, l10n.filterAll),
                  (EntryKind.expense, l10n.filterExpense),
                  (EntryKind.income, l10n.filterIncome),
                ]) ...[
                  ChoiceChip(
                    label: Text(label),
                    selected: kind == value,
                    onSelected: (_) => bloc.add(KindFilterChanged(value)),
                  ),
                  const SizedBox(width: Space.sm),
                ],
                if (state.accounts.length > 1)
                  _AccountFilter(
                    selected: state.filter.accountId,
                    state: state,
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.sm),
        ],
      ),
    );
  }
}

class _AccountFilter extends StatelessWidget {
  const _AccountFilter({required this.selected, required this.state});

  final String? selected;
  final TransactionsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<TransactionsBloc>();
    final name = state.accounts
        .where((a) => a.id == selected)
        .firstOrNull
        ?.name;
    return MenuAnchor(
      builder: (context, controller, _) => FilterChip(
        label: Text(name ?? l10n.filterAllAccounts),
        selected: selected != null,
        avatar: const Icon(Icons.account_balance_wallet_outlined, size: 18),
        onSelected: (_) =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
      menuChildren: [
        MenuItemButton(
          onPressed: () => bloc.add(const AccountFilterChanged(null)),
          child: Text(l10n.filterAllAccounts),
        ),
        for (final a in state.accounts)
          MenuItemButton(
            onPressed: () => bloc.add(AccountFilterChanged(a.id)),
            child: Text(a.name),
          ),
      ],
    );
  }
}

class _List extends StatelessWidget {
  const _List();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<TransactionsBloc>().state;
    if (state.loading && state.groups.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.isEmpty) {
      return state.isFiltered
          ? EmptyState(
              icon: Icons.search_off,
              title: l10n.noResultsTitle,
              message: l10n.noResultsMessage,
            )
          : EmptyState(
              icon: Icons.receipt_long_outlined,
              title: l10n.emptyTransactionsTitle,
              message: l10n.emptyTransactionsMessage,
            );
    }
    return CustomScrollView(
      slivers: [
        for (final group in state.groups) ...[
          SliverToBoxAdapter(child: _DayHeader(group)),
          SliverList.builder(
            itemCount: group.items.length,
            itemBuilder: (context, i) {
              final item = group.items[i];
              return Dismissible(
                key: ValueKey(item.transaction.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: AlignmentDirectional.centerEnd,
                  padding: const EdgeInsets.symmetric(horizontal: Space.xl),
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
                confirmDismiss: (_) => confirmDelete(
                  context,
                  title: l10n.deleteTransactionTitle,
                  message: l10n.deleteTransactionMessage,
                ),
                onDismissed: (_) {
                  context.read<TransactionsBloc>().add(
                    TransactionDeleted(item.transaction.id),
                  );
                  showMessage(context, l10n.transactionDeleted);
                },
                child: TransactionTile(item),
              );
            },
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 88)),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader(this.group);

  final DayGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = context.today;
    final label = group.day == today
        ? l10n.today
        : group.day == today.addDays(-1)
        ? l10n.yesterday
        : context.dates.day(group.day);

    // The day's net per currency; usually one.
    final net = <Money>[];
    for (final item in group.items) {
      final t = item.transaction;
      final signed = t.kind == EntryKind.expense ? -t.amount : t.amount;
      final i = net.indexWhere((m) => m.currency == signed.currency);
      if (i < 0) {
        net.add(signed);
      } else {
        net[i] = net[i] + signed;
      }
    }
    final style = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: context.ledgerColors.textMuted);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          Space.lg,
          Space.lg,
          Space.xs,
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            Text(
              net.map((m) => context.money.format(m, signed: true)).join(' · '),
              style: style?.tabular,
            ),
          ],
        ),
      ),
    );
  }
}
