import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/bloc_factory.dart';
import '../../../core/error/failure.dart';
import '../../../core/format/money_format.dart';
import '../../../core/money/currency.dart';
import '../../../core/presentation/failure_message.dart';
import '../../../core/presentation/formatting.dart';
import '../../../core/presentation/main_currency_listener.dart';
import '../../../core/presentation/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/account.dart';
import 'accounts_cubit.dart';

/// Accounts with their balances; add, edit, archive and delete.
class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        context.read<BlocFactory>().accountList(context.mainCurrency)..start(),
    child: Builder(
      builder: (context) => MainCurrencyListener(
        onChanged: context.read<AccountsCubit>().setMainCurrency,
        child: const _AccountsView(),
      ),
    ),
  );
}

class _AccountsView extends StatelessWidget {
  const _AccountsView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<AccountsCubit>().state;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAccountForm(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.addAccount),
      ),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : state.balances.isEmpty
          ? EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: l10n.emptyAccountsTitle,
              message: l10n.emptyAccountsMessage,
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                PageBody(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionCard(
                          child: MergeSemantics(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.accountsTotal(context.mainCurrency.code),
                                  style: text.bodyMedium?.copyWith(
                                    color: context.ledgerColors.textMuted,
                                  ),
                                ),
                                TotalText(
                                  state.total!,
                                  style: text.headlineMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.md),
                        Card(
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (final b in state.balances) _AccountTile(b),
                            ],
                          ),
                        ),
                        if (state.total!.converted || state.total!.missing)
                          Padding(
                            padding: const EdgeInsets.only(top: Space.md),
                            child: RatesNote(
                              rates: state.rates,
                              missing: state.total!.missing,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile(this.balance);

  final AccountBalance balance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final a = balance.account;
    final muted = context.ledgerColors.textMuted;
    final type = switch (a.type) {
      AccountType.cash => l10n.accountTypeCash,
      AccountType.card => l10n.accountTypeCard,
    };
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
        foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
        child: ExcludeSemantics(
          child: Icon(
            a.type == AccountType.cash
                ? Icons.payments_outlined
                : Icons.credit_card,
          ),
        ),
      ),
      title: Text(a.name, style: a.archived ? TextStyle(color: muted) : null),
      subtitle: Text(
        [type, a.currency.code, if (a.archived) l10n.archived].join(' · '),
        style: TextStyle(color: muted),
      ),
      trailing: AmountText(
        balance.balance,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: a.archived ? muted : null),
      ),
      onTap: () => showAccountForm(context, account: a),
    );
  }
}

/// Opens the form to add an account, or to edit [account].
Future<void> showAccountForm(BuildContext context, {Account? account}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(
        value: context.read<AccountsCubit>(),
        child: _AccountForm(account: account),
      ),
    );

class _AccountForm extends StatefulWidget {
  const _AccountForm({this.account});

  final Account? account;

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  late final _name = TextEditingController(text: widget.account?.name);
  late final _opening = TextEditingController(
    text: widget.account == null
        ? ''
        : editableAmount(widget.account!.openingBalance, context.localeName),
  );
  late AccountType _type = widget.account?.type ?? AccountType.card;
  late Currency _currency = widget.account?.currency ?? context.mainCurrency;
  Failure? _failure;
  bool _openingInvalid = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  /// The opening balance in minor units; a leading minus is allowed, for
  /// a card that starts in debt.
  int? _parseOpening() {
    final raw = _opening.text.trim();
    if (raw.isEmpty) return 0;
    final negative = raw.startsWith('-') || raw.startsWith('−');
    final minor = parseAmount(negative ? raw.substring(1) : raw, _currency);
    if (minor == null) return null;
    return negative ? -minor : minor;
  }

  Future<void> _run(Future<Failure?> Function() action) async {
    setState(() => _busy = true);
    final failure = await action();
    if (!mounted) return;
    if (failure == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _failure = failure;
      });
    }
  }

  void _save() {
    final opening = _parseOpening();
    setState(() => _openingInvalid = opening == null);
    if (opening == null) return;
    final a = widget.account;
    _run(
      () => context.read<AccountsCubit>().save(
        id: a?.id,
        name: _name.text,
        type: _type,
        currency: _currency,
        openingBalanceMinor: opening,
        archived: a?.archived ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<AccountsCubit>();
    final a = widget.account;
    final issue = switch (_failure) {
      ValidationFailure(:final issue) => issue,
      _ => null,
    };
    final nameError =
        issue == ValidationIssue.nameEmpty ||
            issue == ValidationIssue.nameTooLong
        ? failureMessage(l10n, _failure!)
        : null;
    final currencyError = issue == ValidationIssue.currencyMismatch
        ? l10n.currencyLocked
        : null;
    final otherError = _failure != null && issue == null
        ? failureMessage(l10n, _failure!)
        : null;

    return Padding(
      padding: EdgeInsets.only(
        left: Space.xl,
        right: Space.xl,
        bottom: MediaQuery.viewInsetsOf(context).bottom + Space.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              a == null ? l10n.addAccount : l10n.editAccount,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: Space.lg),
            TextField(
              controller: _name,
              autofocus: a == null,
              maxLength: Account.maxNameLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.accountName,
                errorText: nameError,
              ),
            ),
            const SizedBox(height: Space.sm),
            SegmentedButton<AccountType>(
              segments: [
                ButtonSegment(
                  value: AccountType.card,
                  label: Text(l10n.accountTypeCard),
                  icon: const Icon(Icons.credit_card),
                ),
                ButtonSegment(
                  value: AccountType.cash,
                  label: Text(l10n.accountTypeCash),
                  icon: const Icon(Icons.payments_outlined),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: Space.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: DropdownButtonFormField<Currency>(
                    initialValue: _currency,
                    decoration: InputDecoration(
                      labelText: l10n.accountCurrency,
                      errorText: currencyError == null ? null : '',
                    ),
                    items: [
                      for (final c in Currency.values)
                        DropdownMenuItem(value: c, child: Text(c.code)),
                    ],
                    onChanged: (c) => setState(() => _currency = c!),
                  ),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: TextField(
                    controller: _opening,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[0-9.,\s\-−]'),
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: l10n.openingBalance,
                      suffixText: context.money.symbol(_currency),
                      errorText: _openingInvalid
                          ? l10n.errAmountNotPositive
                          : null,
                    ),
                  ),
                ),
              ],
            ),
            if (currencyError != null || otherError != null) ...[
              const SizedBox(height: Space.sm),
              Text(
                currencyError ?? otherError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: Space.xl),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(l10n.save),
            ),
            if (a != null) ...[
              const SizedBox(height: Space.sm),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () => cubit.setArchived(a, archived: !a.archived),
                            ),
                      icon: Icon(
                        a.archived
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                      ),
                      label: Text(a.archived ? l10n.unarchive : l10n.archive),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: _busy
                          ? null
                          : () async {
                              final ok = await confirmDelete(
                                context,
                                title: l10n.deleteAccountTitle(a.name),
                                message: l10n.deleteAccountMessage,
                              );
                              if (ok) await _run(() => cubit.delete(a.id));
                            },
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l10n.delete),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
