// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Pocket Ledger';

  @override
  String get navOverview => 'Übersicht';

  @override
  String get navTransactions => 'Buchungen';

  @override
  String get navBudget => 'Budget';

  @override
  String get navInsights => 'Auswertung';

  @override
  String get accountsTitle => 'Konten';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get openAccounts => 'Konten';

  @override
  String get openSettings => 'Einstellungen';

  @override
  String get demoModeBanner => 'Demomodus: Daten bleiben auf diesem Gerät';

  @override
  String get emptyOverviewTitle => 'Dein Monat auf einen Blick';

  @override
  String get emptyOverviewMessage =>
      'Hier erscheinen Einnahmen, Ausgaben und Budgets.';

  @override
  String get emptyTransactionsTitle => 'Noch keine Buchungen';

  @override
  String get emptyTransactionsMessage =>
      'Lege deine erste Einnahme oder Ausgabe an.';

  @override
  String get emptyBudgetTitle => 'Kein Budget für diesen Monat';

  @override
  String get emptyBudgetMessage =>
      'Lege pro Kategorie ein Limit fest, um zu sehen, was übrig bleibt.';

  @override
  String get emptyInsightsTitle => 'Noch nichts auszuwerten';

  @override
  String get emptyInsightsMessage =>
      'Diagramme erscheinen, sobald es ein paar Buchungen gibt.';

  @override
  String get emptyAccountsTitle => 'Noch keine Konten';

  @override
  String get emptyAccountsMessage =>
      'Füge Bargeld oder eine Bankkarte hinzu, um Salden zu verfolgen.';

  @override
  String get emptySettingsTitle => 'Einstellungen';

  @override
  String get emptySettingsMessage =>
      'Hier stellst du Währung, Sprache, Design und App-Sperre ein.';
}
