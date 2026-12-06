import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/presentation/category_icons.dart';
import 'package:pocket_ledger/l10n/app_localizations.dart';

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    test('every icon has its own name in ${locale.languageCode}', () {
      final l10n = lookupAppLocalizations(locale);
      final labels = [
        for (final key in CategoryIcons.all.keys)
          CategoryIcons.label(l10n, key),
      ];
      expect(labels.toSet(), hasLength(CategoryIcons.all.length));
      expect(labels, everyElement(isNot(contains('_'))));
    });
  }

  test('names are translated', () {
    final de = lookupAppLocalizations(const Locale('de'));
    final tr = lookupAppLocalizations(const Locale('tr'));
    expect(CategoryIcons.label(de, 'pets'), 'Haustiere');
    expect(CategoryIcons.label(tr, 'pets'), 'Evcil hayvanlar');
  });
}
