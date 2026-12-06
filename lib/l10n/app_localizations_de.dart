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
  String get save => 'Speichern';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get delete => 'Löschen';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get seeAll => 'Alle anzeigen';

  @override
  String get uncategorized => 'Ohne Kategorie';

  @override
  String get previousMonth => 'Vorheriger Monat';

  @override
  String get nextMonth => 'Nächster Monat';

  @override
  String get addTransaction => 'Buchung hinzufügen';

  @override
  String get archived => 'Archiviert';

  @override
  String get archive => 'Archivieren';

  @override
  String get unarchive => 'Wiederherstellen';

  @override
  String get overviewIncome => 'Einnahmen';

  @override
  String get overviewSpending => 'Ausgaben';

  @override
  String get overviewNet => 'Diesen Monat übrig';

  @override
  String get overviewBalance => 'Gesamtsaldo';

  @override
  String overviewAccountCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Konten',
      one: '1 Konto',
      zero: 'Keine Konten',
    );
    return '$_temp0';
  }

  @override
  String get overviewBudget => 'Budget';

  @override
  String get overviewRecent => 'Zuletzt';

  @override
  String get overviewNoRecent => 'Diesen Monat noch keine Buchungen.';

  @override
  String budgetLeft(String amount) {
    return '$amount übrig';
  }

  @override
  String budgetOver(String amount) {
    return '$amount drüber';
  }

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$spent von $limit';
  }

  @override
  String budgetSpent(String amount) {
    return '$amount ausgegeben';
  }

  @override
  String ratesFrom(String date) {
    return 'Umgerechnet mit EZB-Referenzkursen vom $date.';
  }

  @override
  String ratesStale(String date) {
    return 'Offline: Kurse vom $date.';
  }

  @override
  String get ratesMissing =>
      'Beträge in anderen Währungen fehlen, bis Wechselkurse geladen sind.';

  @override
  String get approx => 'ca.';

  @override
  String get searchHint => 'Notizen durchsuchen';

  @override
  String get filterAll => 'Alle';

  @override
  String get filterIncome => 'Einnahmen';

  @override
  String get filterExpense => 'Ausgaben';

  @override
  String get filterAllAccounts => 'Alle Konten';

  @override
  String get noResultsTitle => 'Keine Treffer';

  @override
  String get noResultsMessage =>
      'Andere Suche versuchen oder Filter entfernen.';

  @override
  String get clearFilters => 'Filter zurücksetzen';

  @override
  String get today => 'Heute';

  @override
  String get yesterday => 'Gestern';

  @override
  String get transactionDeleted => 'Buchung gelöscht';

  @override
  String get transactionSaved => 'Buchung gespeichert';

  @override
  String get newTransaction => 'Neue Buchung';

  @override
  String get editTransaction => 'Buchung bearbeiten';

  @override
  String get kindExpense => 'Ausgabe';

  @override
  String get kindIncome => 'Einnahme';

  @override
  String get fieldAmount => 'Betrag';

  @override
  String get fieldAccount => 'Konto';

  @override
  String get fieldCategory => 'Kategorie';

  @override
  String get fieldDate => 'Datum';

  @override
  String get fieldNote => 'Notiz';

  @override
  String get fieldNoteHint => 'Optional';

  @override
  String get deleteTransactionTitle => 'Diese Buchung löschen?';

  @override
  String get deleteTransactionMessage => 'Sie wird aus allen Summen entfernt.';

  @override
  String get transactionNotFound => 'Diese Buchung gibt es nicht mehr.';

  @override
  String get needAccountFirst =>
      'Lege zuerst ein Konto an, dann kannst du Buchungen erfassen.';

  @override
  String get errNameEmpty => 'Gib einen Namen ein.';

  @override
  String errNameTooLong(int max) {
    return 'Höchstens $max Zeichen.';
  }

  @override
  String get errAmountNotPositive => 'Gib einen Betrag über null ein.';

  @override
  String get errAmountTooLarge => 'Dieser Betrag ist zu groß.';

  @override
  String errNoteTooLong(int max) {
    return 'Notizen haben höchstens $max Zeichen.';
  }

  @override
  String get errUnknownAccount => 'Wähle ein Konto.';

  @override
  String get errUnknownCategory => 'Wähle eine Kategorie.';

  @override
  String get errCategoryKindMismatch =>
      'Diese Kategorie gehört zur anderen Buchungsart.';

  @override
  String get errCurrencyMismatch => 'Die Währung muss zur Kontowährung passen.';

  @override
  String get errNotFound => 'Dieser Eintrag existiert nicht mehr.';

  @override
  String get errStorage =>
      'Speichern auf diesem Gerät fehlgeschlagen. Bitte erneut versuchen.';

  @override
  String get errNetwork => 'Keine Verbindung. Bitte später erneut versuchen.';

  @override
  String get addAccount => 'Konto hinzufügen';

  @override
  String get editAccount => 'Konto bearbeiten';

  @override
  String get accountName => 'Name';

  @override
  String get accountType => 'Art';

  @override
  String get accountTypeCash => 'Bargeld';

  @override
  String get accountTypeCard => 'Karte';

  @override
  String get accountCurrency => 'Währung';

  @override
  String get openingBalance => 'Anfangssaldo';

  @override
  String accountsTotal(String currency) {
    return 'Summe in $currency';
  }

  @override
  String get currencyLocked =>
      'Die Währung lässt sich nicht mehr ändern, sobald das Konto Buchungen hat.';

  @override
  String deleteAccountTitle(String name) {
    return '$name löschen?';
  }

  @override
  String get deleteAccountMessage =>
      'Damit werden auch alle Buchungen gelöscht. Um sie zu behalten, archiviere das Konto.';

  @override
  String get setLimit => 'Limit setzen';

  @override
  String get removeLimit => 'Limit entfernen';

  @override
  String limitFor(String category) {
    return 'Limit für $category';
  }

  @override
  String get limitAmount => 'Monatslimit';

  @override
  String get noLimit => 'Kein Limit';

  @override
  String get copyLastMonth => 'Vormonat übernehmen';

  @override
  String copiedLimits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Limits übernommen',
      one: '1 Limit übernommen',
      zero: 'Nichts zu übernehmen',
    );
    return '$_temp0';
  }

  @override
  String get budgetTotal => 'Gesamtbudget';

  @override
  String get budgetWithoutLimit => 'Ohne Limit';

  @override
  String get manageCategories => 'Kategorien';

  @override
  String get addCategory => 'Kategorie hinzufügen';

  @override
  String get editCategory => 'Kategorie bearbeiten';

  @override
  String get categoryName => 'Name';

  @override
  String get categoryIcon => 'Symbol';

  @override
  String get categoryColor => 'Farbe';

  @override
  String deleteCategoryTitle(String name) {
    return '$name löschen?';
  }

  @override
  String get deleteCategoryMessage =>
      'Die Buchungen bleiben und erscheinen ohne Kategorie. Die Limits werden entfernt.';

  @override
  String get budgetLimitWarning => 'Fast am Limit';

  @override
  String get budgetLimitOver => 'Über dem Limit';

  @override
  String get insightsByCategory => 'Ausgaben nach Kategorie';

  @override
  String get insightsSixMonths => 'Letzte sechs Monate';

  @override
  String get insightsDaily => 'Ausgaben pro Tag';

  @override
  String get legendIncome => 'Einnahmen';

  @override
  String get legendExpense => 'Ausgaben';

  @override
  String chartCategorySummary(String name, String amount, int percent) {
    return 'Ausgaben nach Kategorie. Größte: $name, $amount, $percent Prozent.';
  }

  @override
  String chartMonthSummary(String month, String income, String expense) {
    return '$month: Einnahmen $income, Ausgaben $expense.';
  }

  @override
  String chartDailySummary(String amount, String date) {
    return 'Höchste Ausgaben: $amount am $date.';
  }

  @override
  String percentOfTotal(int percent) {
    return '$percent %';
  }

  @override
  String get demoGroceries => 'Lebensmittel';

  @override
  String get demoEatingOut => 'Auswärts essen';

  @override
  String get demoTransport => 'Mobilität';

  @override
  String get demoHousing => 'Miete';

  @override
  String get demoUtilities => 'Nebenkosten';

  @override
  String get demoShopping => 'Einkaufen';

  @override
  String get demoHealth => 'Gesundheit';

  @override
  String get demoEntertainment => 'Unterhaltung';

  @override
  String get demoSalary => 'Gehalt';

  @override
  String get demoSideIncome => 'Nebeneinkommen';

  @override
  String get demoWallet => 'Geldbörse';

  @override
  String get demoDebitCard => 'Girokarte';

  @override
  String get demoTravelCard => 'Reisekarte';

  @override
  String get demoNoteSalary => 'Monatsgehalt';

  @override
  String get demoNotePass => 'Monatskarte';

  @override
  String get demoNoteStreaming => 'Streaming';

  @override
  String get iconGroceries => 'Lebensmittel';

  @override
  String get iconEatingOut => 'Essen gehen';

  @override
  String get iconTransport => 'Verkehr';

  @override
  String get iconHousing => 'Wohnen';

  @override
  String get iconUtilities => 'Nebenkosten';

  @override
  String get iconShopping => 'Einkaufen';

  @override
  String get iconHealth => 'Gesundheit';

  @override
  String get iconEntertainment => 'Unterhaltung';

  @override
  String get iconTravel => 'Reisen';

  @override
  String get iconEducation => 'Bildung';

  @override
  String get iconGifts => 'Geschenke';

  @override
  String get iconPets => 'Haustiere';

  @override
  String get iconSalary => 'Gehalt';

  @override
  String get iconSideIncome => 'Nebeneinkommen';

  @override
  String get iconSavings => 'Sparen';

  @override
  String get iconOther => 'Sonstiges';

  @override
  String get errAuthInvalidCredentials => 'E-Mail oder Passwort ist falsch.';

  @override
  String get errAuthEmailNotConfirmed =>
      'Bestätige zuerst deine E-Mail-Adresse über den Link, den wir geschickt haben.';

  @override
  String get errAuthEmailTaken =>
      'Mit dieser E-Mail-Adresse gibt es schon ein Konto.';

  @override
  String get errAuthWeakPassword =>
      'Wähle ein längeres oder weniger gängiges Passwort.';

  @override
  String get errAuthInvalidEmail => 'Gib eine gültige E-Mail-Adresse ein.';

  @override
  String get errAuthSessionExpired =>
      'Deine Sitzung ist abgelaufen. Melde dich erneut an.';

  @override
  String get errAuthUnknown =>
      'Die Anmeldung hat nicht geklappt. Versuche es später noch einmal.';

  @override
  String get settingsSync => 'Synchronisierung';

  @override
  String get syncDemoMode =>
      'Diese Demo speichert ihre Daten auf diesem Gerät. Für die Synchronisierung braucht es ein Supabase-Projekt; die README erklärt die Einrichtung.';

  @override
  String get syncSignedOutTitle => 'Synchronisierung ist aus';

  @override
  String get syncSignedOutMessage =>
      'Melde dich an, um deine Daten auf allen Geräten zu haben. Bis dahin bleiben sie auf diesem Gerät.';

  @override
  String get syncSignIn => 'Anmelden';

  @override
  String get syncSignOut => 'Abmelden';

  @override
  String get syncNow => 'Jetzt synchronisieren';

  @override
  String syncSignedInAs(String email) {
    return 'Angemeldet als $email';
  }

  @override
  String get syncStatusSyncing => 'Wird synchronisiert …';

  @override
  String syncStatusLast(String time) {
    return 'Zuletzt synchronisiert: $time';
  }

  @override
  String get syncStatusNever => 'Noch nicht synchronisiert';

  @override
  String get syncStatusOffline =>
      'Offline. Änderungen bleiben auf diesem Gerät und werden später gesendet.';

  @override
  String get syncStatusRejected =>
      'Der Server hat einige Änderungen nicht angenommen. Sie werden erneut versucht.';

  @override
  String get syncStatusSignInAgain =>
      'Melde dich erneut an, um weiter zu synchronisieren.';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen warten auf das Senden',
      one: '1 Änderung wartet auf das Senden',
      zero: 'Keine Änderungen offen',
    );
    return '$_temp0';
  }

  @override
  String syncConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Änderungen wurden durch neuere von anderen Geräten ersetzt',
      one: '1 Änderung wurde durch eine neuere von einem anderen Gerät ersetzt',
    );
    return '$_temp0';
  }

  @override
  String get syncSignOutTitle => 'Abmelden?';

  @override
  String get syncSignOutMessage =>
      'Deine Daten werden von diesem Gerät entfernt. Sie bleiben in deinem Konto und kommen nach der Anmeldung zurück.';

  @override
  String syncSignOutPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen wurden noch nicht gesendet und gehen verloren.',
      one: '1 Änderung wurde noch nicht gesendet und geht verloren.',
    );
    return '$_temp0';
  }

  @override
  String get authSignUpTitle => 'Konto erstellen';

  @override
  String get authEmail => 'E-Mail';

  @override
  String get authPassword => 'Passwort';

  @override
  String authPasswordTooShort(int min) {
    return 'Verwende mindestens $min Zeichen.';
  }

  @override
  String get authToSignUp => 'Noch kein Konto? Jetzt erstellen';

  @override
  String get authToSignIn => 'Schon ein Konto? Anmelden';

  @override
  String get authConfirmationSent =>
      'Sieh in dein Postfach: Bestätige deine Adresse über den Link, den wir geschickt haben, und melde dich dann an.';

  @override
  String get authLocalDataNote =>
      'Daten, die schon auf diesem Gerät sind, kommen in dein Konto.';

  @override
  String get authShowPassword => 'Passwort anzeigen';

  @override
  String get authHidePassword => 'Passwort verbergen';

  @override
  String get syncSignOutSyncFirst => 'Erst synchronisieren';

  @override
  String get syncSignOutAnyway => 'Trotzdem abmelden';

  @override
  String get syncSignOutSyncFailed =>
      'Nicht alle Änderungen konnten gesendet werden, du bist daher noch angemeldet.';

  @override
  String get settingsGeneral => 'Allgemein';

  @override
  String get settingsMainCurrency => 'Hauptwährung';

  @override
  String get settingsMainCurrencyHint =>
      'Summen über alle Konten werden in dieser Währung angezeigt.';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get languageSystem => 'Sprache des Geräts';

  @override
  String get settingsTheme => 'Design';

  @override
  String get themeSystem => 'Wie das Gerät';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get settingsSecurity => 'Sicherheit';

  @override
  String get settingsAppLock => 'App-Sperre';

  @override
  String get settingsAppLockHint =>
      'Face ID, Fingerabdruck oder den Gerätecode zum Öffnen der App verlangen.';

  @override
  String get settingsAppLockReason =>
      'Bestätige, um die App-Sperre einzuschalten';

  @override
  String get settingsAppLockUnavailable =>
      'Richte auf diesem Gerät einen Code oder Biometrie ein, um die App-Sperre zu nutzen.';

  @override
  String get lockTitle => 'Pocket Ledger ist gesperrt';

  @override
  String get lockUnlock => 'Entsperren';

  @override
  String get lockReason => 'Pocket Ledger entsperren';

  @override
  String get lockFailed => 'Nicht erkannt. Versuche es noch einmal.';

  @override
  String get lockLockedOut =>
      'Zu viele Versuche. Versuche es später noch einmal oder entsperre zuerst das Gerät mit seinem Code.';

  @override
  String get currencyEur => 'Euro';

  @override
  String get currencyUsd => 'US-Dollar';

  @override
  String get currencyGbp => 'Britisches Pfund';

  @override
  String get currencyChf => 'Schweizer Franken';

  @override
  String get currencyTry => 'Türkische Lira';

  @override
  String get currencyPln => 'Polnischer Złoty';

  @override
  String get currencySek => 'Schwedische Krone';

  @override
  String get currencyJpy => 'Japanischer Yen';
}
