import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/error/failure.dart';
import '../../../core/presentation/category_icons.dart';
import '../../../core/presentation/failure_message.dart';
import '../../../core/presentation/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../categories/domain/category.dart';
import 'budget_cubit.dart';

/// Lists, adds, renames and deletes categories.
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = context.watch<BudgetCubit>().state.categories;

    Widget section(String title, EntryKind kind) {
      final items = categories.where((c) => c.kind == kind).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.lg,
              Space.xl,
              Space.lg,
              Space.sm,
            ),
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
          for (final c in items)
            ListTile(
              leading: CategoryAvatar(c),
              title: Text(c.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showCategoryForm(context, category: c),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.manageCategories)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCategoryForm(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.addCategory),
      ),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            section(l10n.filterExpense, EntryKind.expense),
            section(l10n.filterIncome, EntryKind.income),
          ],
        ),
      ),
    );
  }
}

/// Opens the form to add a category, or to edit [category].
Future<void> showCategoryForm(BuildContext context, {Category? category}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(
        value: context.read<BudgetCubit>(),
        child: _CategoryForm(category: category),
      ),
    );

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({this.category});

  final Category? category;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late final _name = TextEditingController(text: widget.category?.name);
  late EntryKind _kind = widget.category?.kind ?? EntryKind.expense;
  late String _icon = widget.category?.icon ?? 'other';
  late int _color = widget.category?.colorIndex ?? 0;
  Failure? _failure;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BudgetCubit>();
    final c = widget.category;
    final palette = context.ledgerColors.categorical;
    final scheme = Theme.of(context).colorScheme;
    final label = Theme.of(context).textTheme.labelLarge;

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
              c == null ? l10n.addCategory : l10n.editCategory,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: Space.lg),
            TextField(
              controller: _name,
              autofocus: c == null,
              maxLength: Category.maxNameLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.categoryName,
                errorText: _failure == null
                    ? null
                    : failureMessage(
                        l10n,
                        _failure!,
                        maxNameLength: Category.maxNameLength,
                      ),
              ),
            ),
            if (c == null) ...[
              const SizedBox(height: Space.sm),
              SegmentedButton<EntryKind>(
                segments: [
                  ButtonSegment(
                    value: EntryKind.expense,
                    label: Text(l10n.kindExpense),
                  ),
                  ButtonSegment(
                    value: EntryKind.income,
                    label: Text(l10n.kindIncome),
                  ),
                ],
                selected: {_kind},
                onSelectionChanged: (s) => setState(() => _kind = s.first),
              ),
            ],
            const SizedBox(height: Space.lg),
            Text(l10n.categoryIcon, style: label),
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final MapEntry(:key, :value) in CategoryIcons.all.entries)
                  IconButton(
                    isSelected: key == _icon,
                    tooltip: CategoryIcons.label(l10n, key),
                    style: IconButton.styleFrom(
                      backgroundColor: key == _icon
                          ? scheme.secondaryContainer
                          : null,
                    ),
                    icon: Icon(value),
                    onPressed: () => setState(() => _icon = key),
                  ),
              ],
            ),
            const SizedBox(height: Space.lg),
            Text(l10n.categoryColor, style: label),
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                for (var i = 0; i < palette.length; i++)
                  Semantics(
                    button: true,
                    selected: i == _color,
                    label: '${l10n.categoryColor} ${i + 1}',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _color = i),
                      child: Container(
                        width: Sizes.minTouchTarget,
                        height: Sizes.minTouchTarget,
                        padding: const EdgeInsets.all(Space.xs),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: i == _color
                                ? scheme.onSurface
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette[i],
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.xl),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => cubit.saveCategory(
                        id: c?.id,
                        name: _name.text,
                        kind: _kind,
                        icon: _icon,
                        colorIndex: _color,
                      ),
                    ),
              child: Text(l10n.save),
            ),
            if (c != null) ...[
              const SizedBox(height: Space.sm),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                onPressed: _busy
                    ? null
                    : () async {
                        final ok = await confirmDelete(
                          context,
                          title: l10n.deleteCategoryTitle(c.name),
                          message: l10n.deleteCategoryMessage,
                        );
                        if (ok) await _run(() => cubit.deleteCategory(c.id));
                      },
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.delete),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
