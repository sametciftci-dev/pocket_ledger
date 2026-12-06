import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/presentation/failure_message.dart';
import 'package:pocket_ledger/l10n/app_localizations.dart';
import 'package:pocket_ledger/l10n/app_localizations_en.dart';

void main() {
  final AppLocalizations l10n = AppLocalizationsEn();

  test('every failure has a message in every language', () {
    final failures = <Failure>[
      for (final issue in ValidationIssue.values) ValidationFailure(issue),
      const NotFoundFailure('accounts', 'a1'),
      const StorageFailure('disk full'),
      const NetworkFailure(statusCode: 500),
      for (final reason in AuthFailureReason.values) AuthFailure(reason),
    ];
    for (final locale in AppLocalizations.supportedLocales) {
      final messages = {
        for (final f in failures)
          failureMessage(lookupAppLocalizations(locale), f),
      };
      // All different and none empty.
      expect(messages, hasLength(failures.length), reason: '$locale');
      expect(messages.every((m) => m.isNotEmpty), isTrue);
    }
  });

  test('names the limit of the name being edited', () {
    const f = ValidationFailure(ValidationIssue.nameTooLong);
    expect(failureMessage(l10n, f), contains('40'));
    expect(failureMessage(l10n, f, maxNameLength: 30), contains('30'));
  });
}
