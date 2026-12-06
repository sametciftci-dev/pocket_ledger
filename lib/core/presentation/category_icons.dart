import 'package:material_ui/material_ui.dart';

/// Icons a category can have, by the key stored in the database.
abstract final class CategoryIcons {
  static const Map<String, IconData> all = {
    'groceries': Icons.shopping_basket_outlined,
    'eating_out': Icons.restaurant_outlined,
    'transport': Icons.directions_bus_outlined,
    'housing': Icons.home_outlined,
    'utilities': Icons.bolt_outlined,
    'shopping': Icons.shopping_bag_outlined,
    'health': Icons.favorite_border,
    'entertainment': Icons.movie_outlined,
    'travel': Icons.flight_outlined,
    'education': Icons.school_outlined,
    'gifts': Icons.card_giftcard_outlined,
    'pets': Icons.pets_outlined,
    'salary': Icons.payments_outlined,
    'side_income': Icons.work_outline,
    'savings': Icons.savings_outlined,
    'other': Icons.category_outlined,
  };

  /// The icon for [key], or a generic one for an unknown key.
  static IconData of(String? key) => all[key] ?? Icons.category_outlined;
}
