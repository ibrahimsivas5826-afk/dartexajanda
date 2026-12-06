// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override String get appTitle => 'DartexAjanda';
  @override String get calendar => 'Takvim';
  @override String get notes => 'Notlar';
  @override String get vault => 'Kasa';
  @override String get gallery => 'Galeri';
  @override String get chat => 'Sohbet';
  @override String get settings => 'Ayarlar';
  @override String get save => 'Kaydet';
  @override String get delete => 'Sil';

  @override String get security => 'GÜVENLİK';
  @override String get appPassword => 'Uygulama Şifresi';
  @override String get biometricLock => 'Biyometrik Kilit';
  @override String get ads => 'REKLAM';
  @override String get removeAds => 'Reklamları Kaldır';
  @override String get adsRemoved => 'Reklamlar Kaldırıldı';
  @override String get adsRemovedSubtitle => 'Uygulama reklamsız kullanımdadır.';
  @override String get backup => 'YEDEKLEME';
  @override String get backupToDevice => 'Yedeği Kaydet / Gönder';
  @override String get restoreFromBackup => 'Yedekten Geri Yükle';
  @override String get preferences => 'TERCİHLER';
  @override String get darkTheme => 'Koyu Tema';
  @override String get appLanguage => 'Uygulama Dili';
  @override String get about => 'HAKKINDA';
  @override String get sendFeedback => 'Geri Bildirim Gönder';
  @override String get shareApp => 'Uygulamayı Paylaş';
  @override String get privacyPolicy => 'Gizlilik Politikası';
  @override String get appInfo => 'Uygulama Hakkında';
  @override String get languageDialogTitle => 'Uygulama Dili';
  @override String get close => 'Kapat';

  @override String get weeklyAgenda => 'Haftalık Ajanda';
  @override String get noNoteFound => 'Not bulunamadı.';
  @override String get newReminder => 'Yeni Hatırlatıcı';
  @override String get editReminder => 'Düzenle';
  @override String get yourNote => 'Notunuz...';
  @override String get selectTime => 'Saat Seç';
  @override String get cancel => 'İptal';
  @override String get deleteConfirm => 'Silme Onayı';
  @override String get deleteConfirmMessage => 'Bu notu silmek istediğinize emin misiniz?';
  @override String get giveUp => 'Vazgeç';

  @override String weekDay(int day) {
    const days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    return days[day];
  }

  @override String month(int month) {
    const months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 
                    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
    return months[month - 1];
  }

  @override String get noRemindersYet => 'Henüz hatırlatıcı eklenmemiş';
  @override String get addReminderFromCalendar => 'Takvim sayfasından hatırlatıcı ekleyin';
  @override String get reminders => 'hatırlatıcı';

  @override String get addPasswordTitle => 'Şifre Ekle';
  @override String get siteAppName => 'Site / Uygulama Adı';
  @override String get usernameEmail => 'Kullanıcı Adı / E-posta';
  @override String get password => 'Şifre';
  @override String get passwordSaved => 'Şifre kaydedildi!';
  @override String get editPasswordTitle => 'Şifre Düzenle';
  @override String get passwordUpdated => 'Şifre güncellendi!';
  @override String get update => 'Güncelle';
  @override String get passwordManager => 'Şifre Yöneticisi';
  @override String get showHidePasswords => 'Şifreleri Göster/Gizle';
  @override String get noPasswordsYet => 'Henüz şifre kaydedilmemiş';
  @override String get addPasswordButton => '+ butonuna tıklayarak şifre ekleyin';
  @override String get copied => 'kopyalandı!';
  @override String get edit => 'Düzenle';

  // Galeri
  @override String get noFilesYet => 'Henüz dosya yok';
  @override String get addFileHint => '+ butonuna tıklayarak fotoğraf veya belge ekleyin';
  @override String get takePhoto => 'Fotoğraf Çek';
  @override String get chooseFromGallery => 'Galeriden Fotoğraf Seç';
  @override String get addDocument => 'Belge Ekle (PDF, Word, Excel)';
  @override String get newAlbum => 'Yeni Albüm';
  @override String get albumName => 'Albüm adı';
  @override String get create => 'Oluştur';
  @override String get selectAlbum => 'Albüm Seç';
  @override String get fileAdded => 'Dosya eklendi!';
  @override String get fileDeleted => 'Dosya silindi!';
  @override String get allFiles => 'Tümü';
  @override String get defaultAlbum => 'Genel';
    @override String get chatTitle => 'DartexAjanda AI (Sesli)';
  @override String get chatHint => 'Mesajınızı yazın veya konuşun...';
  @override String get clearChatTitle => 'Sohbeti Sil';
  @override String get clearChatMessage => 'Geçmişi temizlemek istediğine emin misin?';
  @override String get microphonePermissionDenied => '❌ Mikrofon izni gerekli.';
  @override String get allNotesDeleted => '✅ Tüm notlar silindi.';
  @override String get backupCreated => '✅ Yedek alındı (Download klasörüne).';
  @override String get backupRestored => '✅ Yedek geri yüklendi. Uygulama yeniden başlatılıyor...';
  @override String get themeChanged => '✅ Tema değiştirildi. Uygulama yeniden başlatılıyor...';
  @override String get storagePermissionRequired => '❌ Depolama izni gerekli.';
  @override String get backupFileNotFound => '❌ Yedek dosyası bulunamadı.';
  @override String get apiError => 'API hatası';
  @override String get connectionError => 'Bağlantı sorunu';
  @override String passwordSavedFor(String site) => '✅ $site için şifre kaydedildi.';
  @override String calendarEventAdded(String title, String dateStr, String timeStr) => '✅ Takvime eklendi: $title ($dateStr $timeStr)';
  // Giriş ekranı
  @override String get enterPin => 'PIN Kodunu Girin';
  @override String get signIn => 'Giriş Yap';
  @override String get useFingerprint => 'Parmak izi kullan';
  @override String get retry => 'Tekrar Dene';
  @override String get pinLogin => 'PIN ile giriş yap';
  @override String get welcome => 'Hoş Geldiniz';
  @override String get setPinDescription => 'Uygulamaya erişmek için 4 haneli bir PIN belirleyin.';
  @override String get newPin => 'Yeni PIN';
  @override String get confirmPin => 'PIN Tekrar';
  @override String get pinFourDigitError => 'PIN 4 haneli olmalıdır.';
  @override String get pinMismatchError => 'PIN\'ler eşleşmiyor.';}