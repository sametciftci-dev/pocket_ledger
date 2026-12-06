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
  String get save => 'Kaydet';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get delete => 'Sil';

  @override
  String get edit => 'Düzenle';

  @override
  String get seeAll => 'Tümünü gör';

  @override
  String get uncategorized => 'Kategorisiz';

  @override
  String get previousMonth => 'Önceki ay';

  @override
  String get nextMonth => 'Sonraki ay';

  @override
  String get addTransaction => 'İşlem ekle';

  @override
  String get archived => 'Arşivlendi';

  @override
  String get archive => 'Arşivle';

  @override
  String get unarchive => 'Geri al';

  @override
  String get overviewIncome => 'Gelir';

  @override
  String get overviewSpending => 'Harcama';

  @override
  String get overviewNet => 'Bu ay kalan';

  @override
  String get overviewBalance => 'Toplam bakiye';

  @override
  String overviewAccountCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hesap',
      zero: 'Hesap yok',
    );
    return '$_temp0';
  }

  @override
  String get overviewBudget => 'Bütçe';

  @override
  String get overviewRecent => 'Son işlemler';

  @override
  String get overviewNoRecent => 'Bu ay henüz işlem yok.';

  @override
  String budgetLeft(String amount) {
    return '$amount kaldı';
  }

  @override
  String budgetOver(String amount) {
    return '$amount aşıldı';
  }

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$limit limitin $spent kadarı';
  }

  @override
  String budgetSpent(String amount) {
    return '$amount harcandı';
  }

  @override
  String ratesFrom(String date) {
    return '$date tarihli ECB referans kurlarıyla çevrildi.';
  }

  @override
  String ratesStale(String date) {
    return 'Çevrimdışı: $date kurları kullanılıyor.';
  }

  @override
  String get ratesMissing =>
      'Döviz kurları yüklenene kadar diğer para birimlerindeki tutarlar dahil edilmiyor.';

  @override
  String get approx => 'yaklaşık';

  @override
  String get searchHint => 'Notlarda ara';

  @override
  String get filterAll => 'Tümü';

  @override
  String get filterIncome => 'Gelir';

  @override
  String get filterExpense => 'Gider';

  @override
  String get filterAllAccounts => 'Tüm hesaplar';

  @override
  String get noResultsTitle => 'Sonuç yok';

  @override
  String get noResultsMessage =>
      'Başka bir arama deneyin ya da bir filtreyi kaldırın.';

  @override
  String get clearFilters => 'Filtreleri temizle';

  @override
  String get today => 'Bugün';

  @override
  String get yesterday => 'Dün';

  @override
  String get transactionDeleted => 'İşlem silindi';

  @override
  String get transactionSaved => 'İşlem kaydedildi';

  @override
  String get newTransaction => 'Yeni işlem';

  @override
  String get editTransaction => 'İşlemi düzenle';

  @override
  String get kindExpense => 'Gider';

  @override
  String get kindIncome => 'Gelir';

  @override
  String get fieldAmount => 'Tutar';

  @override
  String get fieldAccount => 'Hesap';

  @override
  String get fieldCategory => 'Kategori';

  @override
  String get fieldDate => 'Tarih';

  @override
  String get fieldNote => 'Not';

  @override
  String get fieldNoteHint => 'İsteğe bağlı';

  @override
  String get deleteTransactionTitle => 'Bu işlem silinsin mi?';

  @override
  String get deleteTransactionMessage => 'Tüm toplamlardan çıkarılır.';

  @override
  String get transactionNotFound => 'Bu işlem artık yok.';

  @override
  String get needAccountFirst =>
      'Önce bir hesap ekleyin, sonra işlemleri ona kaydedin.';

  @override
  String get errNameEmpty => 'Bir ad girin.';

  @override
  String errNameTooLong(int max) {
    return 'En fazla $max karakter kullanın.';
  }

  @override
  String get errAmountNotPositive => 'Sıfırdan büyük bir tutar girin.';

  @override
  String get errAmountTooLarge => 'Bu tutar çok büyük.';

  @override
  String errNoteTooLong(int max) {
    return 'Notlar en fazla $max karakter olabilir.';
  }

  @override
  String get errUnknownAccount => 'Bir hesap seçin.';

  @override
  String get errUnknownCategory => 'Bir kategori seçin.';

  @override
  String get errCategoryKindMismatch => 'Bu kategori diğer işlem türüne ait.';

  @override
  String get errCurrencyMismatch =>
      'Para birimi hesabın para birimiyle aynı olmalı.';

  @override
  String get errNotFound => 'Bu kayıt artık yok.';

  @override
  String get errStorage => 'Bu cihaza kaydedilemedi. Lütfen tekrar deneyin.';

  @override
  String get errNetwork => 'Bağlantı yok. Lütfen daha sonra tekrar deneyin.';

  @override
  String get addAccount => 'Hesap ekle';

  @override
  String get editAccount => 'Hesabı düzenle';

  @override
  String get accountName => 'Ad';

  @override
  String get accountType => 'Tür';

  @override
  String get accountTypeCash => 'Nakit';

  @override
  String get accountTypeCard => 'Kart';

  @override
  String get accountCurrency => 'Para birimi';

  @override
  String get openingBalance => 'Açılış bakiyesi';

  @override
  String accountsTotal(String currency) {
    return '$currency cinsinden toplam';
  }

  @override
  String get currencyLocked =>
      'Hesapta işlem olduktan sonra para birimi değiştirilemez.';

  @override
  String deleteAccountTitle(String name) {
    return '$name silinsin mi?';
  }

  @override
  String get deleteAccountMessage =>
      'Bu, hesabın tüm işlemlerini de siler. Saklamak için hesabı arşivleyin.';

  @override
  String get setLimit => 'Limit belirle';

  @override
  String get removeLimit => 'Limiti kaldır';

  @override
  String limitFor(String category) {
    return '$category için limit';
  }

  @override
  String get limitAmount => 'Aylık limit';

  @override
  String get noLimit => 'Limit yok';

  @override
  String get copyLastMonth => 'Geçen ayı kopyala';

  @override
  String copiedLimits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count limit kopyalandı',
      zero: 'Kopyalanacak limit yok',
    );
    return '$_temp0';
  }

  @override
  String get budgetTotal => 'Toplam bütçe';

  @override
  String get budgetWithoutLimit => 'Limitsiz';

  @override
  String get manageCategories => 'Kategoriler';

  @override
  String get addCategory => 'Kategori ekle';

  @override
  String get editCategory => 'Kategoriyi düzenle';

  @override
  String get categoryName => 'Ad';

  @override
  String get categoryIcon => 'Simge';

  @override
  String get categoryColor => 'Renk';

  @override
  String deleteCategoryTitle(String name) {
    return '$name silinsin mi?';
  }

  @override
  String get deleteCategoryMessage =>
      'İşlemleri kalır ve kategorisiz görünür. Bütçe limitleri kaldırılır.';

  @override
  String get budgetLimitWarning => 'Limite yakın';

  @override
  String get budgetLimitOver => 'Limit aşıldı';

  @override
  String get insightsByCategory => 'Kategoriye göre harcama';

  @override
  String get insightsSixMonths => 'Son altı ay';

  @override
  String get insightsDaily => 'Günlük harcama';

  @override
  String get legendIncome => 'Gelir';

  @override
  String get legendExpense => 'Harcama';

  @override
  String chartCategorySummary(String name, String amount, int percent) {
    return 'Kategoriye göre harcama. En büyük: $name, $amount, yüzde $percent.';
  }

  @override
  String chartMonthSummary(String month, String income, String expense) {
    return '$month: gelir $income, harcama $expense.';
  }

  @override
  String chartDailySummary(String amount, String date) {
    return 'En yüksek harcama: $date tarihinde $amount.';
  }

  @override
  String percentOfTotal(int percent) {
    return '%$percent';
  }

  @override
  String get demoGroceries => 'Market';

  @override
  String get demoEatingOut => 'Dışarıda yemek';

  @override
  String get demoTransport => 'Ulaşım';

  @override
  String get demoHousing => 'Kira';

  @override
  String get demoUtilities => 'Faturalar';

  @override
  String get demoShopping => 'Alışveriş';

  @override
  String get demoHealth => 'Sağlık';

  @override
  String get demoEntertainment => 'Eğlence';

  @override
  String get demoSalary => 'Maaş';

  @override
  String get demoSideIncome => 'Ek gelir';

  @override
  String get demoWallet => 'Cüzdan';

  @override
  String get demoDebitCard => 'Banka kartı';

  @override
  String get demoTravelCard => 'Seyahat kartı';

  @override
  String get demoNoteSalary => 'Aylık maaş';

  @override
  String get demoNotePass => 'Aylık abonman';

  @override
  String get demoNoteStreaming => 'Dijital yayın aboneliği';

  @override
  String get iconGroceries => 'Market alışverişi';

  @override
  String get iconEatingOut => 'Dışarıda yemek';

  @override
  String get iconTransport => 'Ulaşım';

  @override
  String get iconHousing => 'Konut';

  @override
  String get iconUtilities => 'Faturalar';

  @override
  String get iconShopping => 'Alışveriş';

  @override
  String get iconHealth => 'Sağlık';

  @override
  String get iconEntertainment => 'Eğlence';

  @override
  String get iconTravel => 'Seyahat';

  @override
  String get iconEducation => 'Eğitim';

  @override
  String get iconGifts => 'Hediyeler';

  @override
  String get iconPets => 'Evcil hayvanlar';

  @override
  String get iconSalary => 'Maaş';

  @override
  String get iconSideIncome => 'Ek gelir';

  @override
  String get iconSavings => 'Birikim';

  @override
  String get iconOther => 'Diğer';

  @override
  String get errAuthInvalidCredentials => 'E-posta veya şifre yanlış.';

  @override
  String get errAuthEmailNotConfirmed =>
      'Önce gönderdiğimiz bağlantıyla e-posta adresini doğrula.';

  @override
  String get errAuthEmailTaken => 'Bu e-posta adresiyle bir hesap zaten var.';

  @override
  String get errAuthWeakPassword =>
      'Daha uzun ya da daha az yaygın bir şifre seç.';

  @override
  String get errAuthInvalidEmail => 'Geçerli bir e-posta adresi gir.';

  @override
  String get errAuthSessionExpired => 'Oturumun sona erdi. Tekrar giriş yap.';

  @override
  String get errAuthUnknown => 'Giriş yapılamadı. Daha sonra tekrar dene.';

  @override
  String get settingsSync => 'Senkronizasyon';

  @override
  String get syncDemoMode =>
      'Bu demo verilerini bu cihazda tutar. Senkronizasyon için bir Supabase projesi gerekir; kurulumu README\'de anlatılıyor.';

  @override
  String get syncSignedOutTitle => 'Senkronizasyon kapalı';

  @override
  String get syncSignedOutMessage =>
      'Verilerini tüm cihazlarında görmek için giriş yap. O zamana kadar bu cihazda kalır.';

  @override
  String get syncSignIn => 'Giriş yap';

  @override
  String get syncSignOut => 'Çıkış yap';

  @override
  String get syncNow => 'Şimdi senkronize et';

  @override
  String syncSignedInAs(String email) {
    return '$email olarak giriş yapıldı';
  }

  @override
  String get syncStatusSyncing => 'Senkronize ediliyor…';

  @override
  String syncStatusLast(String time) {
    return 'Son senkronizasyon: $time';
  }

  @override
  String get syncStatusNever => 'Henüz senkronize edilmedi';

  @override
  String get syncStatusOffline =>
      'Çevrimdışı. Değişiklikler bu cihazda tutulur ve sonra gönderilir.';

  @override
  String get syncStatusRejected =>
      'Sunucu bazı değişiklikleri kabul etmedi. Tekrar denenecek.';

  @override
  String get syncStatusSignInAgain =>
      'Senkronizasyona devam etmek için tekrar giriş yap.';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count değişiklik gönderilmeyi bekliyor',
      zero: 'Bekleyen değişiklik yok',
    );
    return '$_temp0';
  }

  @override
  String syncConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count değişiklik, başka bir cihazdaki daha yeni sürümle değiştirildi',
    );
    return '$_temp0';
  }

  @override
  String get syncSignOutTitle => 'Çıkış yapılsın mı?';

  @override
  String get syncSignOutMessage =>
      'Verilerin bu cihazdan silinir. Hesabında kalır ve giriş yaptığında geri gelir.';

  @override
  String syncSignOutPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count değişiklik henüz gönderilmedi ve kaybolacak.',
    );
    return '$_temp0';
  }

  @override
  String get authSignUpTitle => 'Hesap oluştur';

  @override
  String get authEmail => 'E-posta';

  @override
  String get authPassword => 'Şifre';

  @override
  String authPasswordTooShort(int min) {
    return 'En az $min karakter kullan.';
  }

  @override
  String get authToSignUp => 'Hesabın yok mu? Oluştur';

  @override
  String get authToSignIn => 'Zaten hesabın var mı? Giriş yap';

  @override
  String get authConfirmationSent =>
      'Gelen kutunu kontrol et: gönderdiğimiz bağlantıyla adresini doğrula, sonra giriş yap.';

  @override
  String get authLocalDataNote =>
      'Bu cihazdaki mevcut veriler hesabına eklenir.';

  @override
  String get authShowPassword => 'Şifreyi göster';

  @override
  String get authHidePassword => 'Şifreyi gizle';

  @override
  String get syncSignOutSyncFirst => 'Önce senkronize et';

  @override
  String get syncSignOutAnyway => 'Yine de çıkış yap';

  @override
  String get syncSignOutSyncFailed =>
      'Tüm değişiklikler gönderilemediği için oturumun açık kaldı.';

  @override
  String get settingsGeneral => 'Genel';

  @override
  String get settingsMainCurrency => 'Ana para birimi';

  @override
  String get settingsMainCurrencyHint =>
      'Tüm hesapların toplamı bu para biriminde gösterilir.';

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get languageSystem => 'Cihazın dili';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeSystem => 'Cihaz ayarı';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get settingsSecurity => 'Güvenlik';

  @override
  String get settingsAppLock => 'Uygulama kilidi';

  @override
  String get settingsAppLockHint =>
      'Uygulamayı açmak için Face ID, parmak izi veya cihaz şifresi iste.';

  @override
  String get settingsAppLockReason => 'Uygulama kilidini açmak için doğrula';

  @override
  String get settingsAppLockUnavailable =>
      'Uygulama kilidini kullanmak için bu cihazda bir şifre veya biyometri ayarla.';

  @override
  String get lockTitle => 'Pocket Ledger kilitli';

  @override
  String get lockUnlock => 'Kilidi aç';

  @override
  String get lockReason => 'Pocket Ledger kilidini aç';

  @override
  String get lockFailed => 'Tanınmadı. Tekrar dene.';

  @override
  String get lockLockedOut =>
      'Çok fazla deneme. Daha sonra tekrar dene veya önce cihazın kilidini şifresiyle aç.';

  @override
  String get currencyEur => 'Euro';

  @override
  String get currencyUsd => 'ABD doları';

  @override
  String get currencyGbp => 'İngiliz sterlini';

  @override
  String get currencyChf => 'İsviçre frangı';

  @override
  String get currencyTry => 'Türk lirası';

  @override
  String get currencyPln => 'Polonya zlotisi';

  @override
  String get currencySek => 'İsveç kronu';

  @override
  String get currencyJpy => 'Japon yeni';
}
