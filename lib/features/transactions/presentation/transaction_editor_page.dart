import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/bloc_factory.dart';
import '../../../core/error/failure.dart';
import '../../../core/presentation/failure_message.dart';
import '../../../core/presentation/formatting.dart';
import '../../../core/presentation/widgets.dart';
import '../../../core/router/routes.dart';
import '../../../core/time/local_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/domain/category.dart';
import '../domain/transaction.dart';
import 'transaction_form_bloc.dart';

/// Creates a transaction, or edits the one with [id].
class TransactionEditorPage extends StatelessWidget {
  const TransactionEditorPage({this.id, super.key});

  final String? id;

  @override
  Widget build(BuildContext context) {
    // Read here, not in `create`: the form is filled once, in this locale.
    final locale = context.localeName;
    return BlocProvider(
      create: (context) =>
          context.read<BlocFactory>().transactionForm(locale)
            ..add(FormStarted(id: id)),
      child: const _EditorView(),
    );
  }
}

class _EditorView extends StatelessWidget {
  const _EditorView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<TransactionFormBloc>();
    final state = context.watch<TransactionFormBloc>().state;

    return BlocListener<TransactionFormBloc, TransactionFormState>(
      listenWhen: (a, b) =>
          a.status != b.status || (b.failure != null && a.failure != b.failure),
      listener: (context, s) {
        if (s.status == FormStatus.saved) {
          showMessage(context, l10n.transactionSaved);
          context.pop();
        } else if (s.status == FormStatus.deleted) {
          showMessage(context, l10n.transactionDeleted);
          context.pop();
        } else if (s.failure case final StorageFailure f) {
          showFailure(context, f);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(state.isNew ? l10n.newTransaction : l10n.editTransaction),
          actions: [
            if (!state.isNew && state.status == FormStatus.editing)
              IconButton(
                tooltip: l10n.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final ok = await confirmDelete(
                    context,
                    title: l10n.deleteTransactionTitle,
                    message: l10n.deleteTransactionMessage,
                  );
                  if (ok) bloc.add(const FormDeleteRequested());
                },
              ),
          ],
        ),
        body: switch (state.status) {
          FormStatus.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          FormStatus.notFound => EmptyState(
            icon: Icons.search_off,
            title: l10n.transactionNotFound,
          ),
          _ when state.accounts.isEmpty => EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: l10n.needAccountFirst,
            action: FilledButton(
              onPressed: () => context.pushReplacement(Routes.accounts),
              child: Text(l10n.addAccount),
            ),
          ),
          _ => const _Form(),
        },
      ),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final TransactionFormState _initial = context
      .read<TransactionFormBloc>()
      .state;
  late final _amount = TextEditingController(text: _initial.amountText);
  late final _note = TextEditingController(text: _initial.note);

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<TransactionFormBloc>();
    final state = context.watch<TransactionFormBloc>().state;
    final account = state.account;
    final showErrors = state.showErrors;
    final saving = state.status == FormStatus.saving;

    String? error(ValidationIssue issue) =>
        failureMessage(l10n, ValidationFailure(issue));
    final amountError = showErrors && state.amountIssue != null
        ? error(state.amountIssue!)
        : null;
    final categoryError =
        showErrors && state.categoryId == null && state.failure != null
        ? error(ValidationIssue.unknownCategory)
        : null;
    final otherError = switch (state.failure) {
      ValidationFailure(issue: final i)
          when i != ValidationIssue.unknownCategory =>
        error(i),
      NotFoundFailure() => l10n.errNotFound,
      _ => null,
    };

    return ListView(
      padding: const EdgeInsets.all(Space.lg),
      children: [
        PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<EntryKind>(
                segments: [
                  ButtonSegment(
                    value: EntryKind.expense,
                    label: Text(l10n.kindExpense),
                    icon: const Icon(Icons.arrow_upward),
                  ),
                  ButtonSegment(
                    value: EntryKind.income,
                    label: Text(l10n.kindIncome),
                    icon: const Icon(Icons.arrow_downward),
                  ),
                ],
                selected: {state.kind},
                onSelectionChanged: (s) => bloc.add(KindChanged(s.first)),
              ),
              const SizedBox(height: Space.xl),
              TextField(
                controller: _amount,
                autofocus: state.isNew,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s]')),
                ],
                style: Theme.of(context).textTheme.headlineMedium?.tabular,
                decoration: InputDecoration(
                  labelText: l10n.fieldAmount,
                  suffixText: account == null
                      ? null
                      : context.money.symbol(account.currency),
                  errorText: amountError,
                ),
                onChanged: (t) => bloc.add(AmountChanged(t)),
              ),
              const SizedBox(height: Space.lg),
              DropdownButtonFormField<String>(
                initialValue: state.accountId,
                decoration: InputDecoration(labelText: l10n.fieldAccount),
                items: [
                  for (final a in state.accounts)
                    DropdownMenuItem(
                      value: a.id,
                      child: Text('${a.name} · ${a.currency.code}'),
                    ),
                ],
                onChanged: (id) {
                  if (id != null) bloc.add(AccountChanged(id));
                },
              ),
              const SizedBox(height: Space.xl),
              Text(
                l10n.fieldCategory,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: Space.sm),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final c in state.categoriesForKind)
                    ChoiceChip(
                      // The avatar shows the category; a check would hide it.
                      showCheckmark: false,
                      avatar: CategoryAvatar(c, size: 24),
                      label: Text(c.name),
                      selected: c.id == state.categoryId,
                      onSelected: (_) => bloc.add(CategoryChanged(c.id)),
                    ),
                ],
              ),
              if (categoryError != null) ...[
                const SizedBox(height: Space.xs),
                Text(
                  categoryError,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: Space.xl),
              _DateField(
                date: state.date,
                onChanged: (d) => bloc.add(DateChanged(d)),
              ),
              const SizedBox(height: Space.lg),
              TextField(
                controller: _note,
                maxLength: Transaction.maxNoteLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.fieldNote,
                  hintText: l10n.fieldNoteHint,
                ),
                onChanged: (t) => bloc.add(NoteChanged(t)),
              ),
              if (otherError != null) ...[
                Text(
                  otherError,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: Space.md),
              ],
              const SizedBox(height: Space.md),
              FilledButton(
                onPressed: saving
                    ? null
                    : () => bloc.add(const FormSubmitted()),
                child: Text(l10n.save),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.onChanged});

  final LocalDate date;
  final ValueChanged<LocalDate> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.sm),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date.toDateTime(),
          firstDate: DateTime(2000),
          lastDate: context.today.addDays(366).toDateTime(),
        );
        if (picked != null) onChanged(LocalDate.fromDateTime(picked));
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: l10n.fieldDate,
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(context.dates.date(date)),
      ),
    );
  }
}
