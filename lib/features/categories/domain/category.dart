import 'package:equatable/equatable.dart';

/// Whether money comes in or goes out. Categories and transactions both
/// have one.
enum EntryKind { income, expense }

/// A label for transactions, such as Groceries or Salary. Budgets set a
/// limit per expense category.
final class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    required this.kind,
    required this.icon,
    required this.colorIndex,
    this.archived = false,
  });

  static const maxNameLength = 30;

  final String id;
  final String name;
  final EntryKind kind;

  /// A key from the app's icon set, such as `groceries`. Stored as a key so
  /// the icon font can change without a data migration.
  final String icon;

  /// Index into the chart palette.
  final int colorIndex;

  final bool archived;

  Category copyWith({
    String? name,
    String? icon,
    int? colorIndex,
    bool? archived,
  }) => Category(
    id: id,
    name: name ?? this.name,
    kind: kind,
    icon: icon ?? this.icon,
    colorIndex: colorIndex ?? this.colorIndex,
    archived: archived ?? this.archived,
  );

  @override
  List<Object?> get props => [id, name, kind, icon, colorIndex, archived];
}
