// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Pocket Ledger';

  @override
  String get navOverview => 'Özet';

  @override
  String get navTransactions => 'İşlemler';

  @override
  String get navBudget => 'Bütçe';

  @override
  String get navInsights => 'Analiz';

  @override
  String get accountsTitle => 'Hesaplar';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get openAccounts => 'Hesaplar';

  @override
  String get openSettings => 'Ayarlar';

  @override
  String get demoModeBanner => 'Demo modu: veriler bu cihazda kalır';

  @override
  String get emptyOverviewTitle => 'Ayın bir bakışta';

  @override
  String get emptyOverviewMessage =>
      'Gelir, harcama ve bütçeler burada görünecek.';

  @override
  String get emptyTransactionsTitle => 'Henüz işlem yok';

  @override
  String get emptyTransactionsMessage =>
      'Başlamak için ilk gelirini ya da giderini ekle.';

  @override
  String get emptyBudgetTitle => 'Bu ay için bütçe yok';

  @override
  String get emptyBudgetMessage =>
      'Ne kadar kaldığını görmek için kategori başına limit koy.';

  @override
  String get emptyInsightsTitle => 'Henüz grafik yok';

  @override
  String get emptyInsightsMessage =>
      'Birkaç işlem olunca grafikler burada görünür.';

  @override
  String get emptyAccountsTitle => 'Henüz hesap yok';

  @override
  String get emptyAccountsMessage =>
      'Bakiyeleri izlemek için nakit ya da banka kartı ekle.';

  @override
  String get emptySettingsTitle => 'Ayarlar';

  @override
  String get emptySettingsMessage =>
      'Para birimi, dil, tema ve uygulama kilidi burada olacak.';
}
