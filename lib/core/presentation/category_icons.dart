import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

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

  /// The translated name of the icon [key], for tooltips and screen
  /// readers.
  static String label(AppLocalizations l10n, String key) => switch (key) {
    'groceries' => l10n.iconGroceries,
    'eating_out' => l10n.iconEatingOut,
    'transport' => l10n.iconTransport,
    'housing' => l10n.iconHousing,
    'utilities' => l10n.iconUtilities,
    'shopping' => l10n.iconShopping,
    'health' => l10n.iconHealth,
    'entertainment' => l10n.iconEntertainment,
    'travel' => l10n.iconTravel,
    'education' => l10n.iconEducation,
    'gifts' => l10n.iconGifts,
    'pets' => l10n.iconPets,
    'salary' => l10n.iconSalary,
    'side_income' => l10n.iconSideIncome,
    'savings' => l10n.iconSavings,
    _ => l10n.iconOther,
  };
}
