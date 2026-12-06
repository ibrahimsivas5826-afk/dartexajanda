// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override String get appTitle => 'DartexAjanda';
  @override String get calendar => 'Kalender';
  @override String get notes => 'Notizen';
  @override String get vault => 'Tresor';
  @override String get gallery => 'Galerie';
  @override String get chat => 'Chat';
  @override String get settings => 'Einstellungen';
  @override String get save => 'Speichern';
  @override String get delete => 'Löschen';

  @override String get security => 'SICHERHEIT';
  @override String get appPassword => 'App-Passwort';
  @override String get biometricLock => 'Biometrische Sperre';
  @override String get ads => 'WERBUNG';
  @override String get removeAds => 'Werbung entfernen';
  @override String get adsRemoved => 'Werbung entfernt';
  @override String get adsRemovedSubtitle => 'Die App ist werbefrei.';
  @override String get backup => 'BACKUP';
  @override String get backupToDevice => 'Sicherung speichern / senden';
  @override String get restoreFromBackup => 'Aus Backup wiederherstellen';
  @override String get preferences => 'EINSTELLUNGEN';
  @override String get darkTheme => 'Dunkles Design';
  @override String get appLanguage => 'App-Sprache';
  @override String get about => 'ÜBER';
  @override String get sendFeedback => 'Feedback senden';
  @override String get shareApp => 'App teilen';
  @override String get privacyPolicy => 'Datenschutzerklärung';
  @override String get appInfo => 'App-Info';
  @override String get languageDialogTitle => 'App-Sprache';
  @override String get close => 'Schließen';

  @override String get weeklyAgenda => 'Wochenplan';
  @override String get noNoteFound => 'Keine Notizen gefunden.';
  @override String get newReminder => 'Neue Erinnerung';
  @override String get editReminder => 'Bearbeiten';
  @override String get yourNote => 'Ihre Notiz...';
  @override String get selectTime => 'Zeit wählen';
  @override String get cancel => 'Abbrechen';
  @override String get deleteConfirm => 'Löschbestätigung';
  @override String get deleteConfirmMessage => 'Möchten Sie diese Notiz wirklich löschen?';
  @override String get giveUp => 'Aufgeben';

  @override String weekDay(int day) {
    const days = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    return days[day];
  }

  @override String month(int month) {
    const months = ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni',
                    'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];
    return months[month - 1];
  }

  @override String get noRemindersYet => 'Noch keine Erinnerungen hinzugefügt';
  @override String get addReminderFromCalendar => 'Fügen Sie Erinnerungen von der Kalenderseite hinzu';
  @override String get reminders => 'Erinnerungen';

  @override String get addPasswordTitle => 'Passwort hinzufügen';
  @override String get siteAppName => 'Website / App-Name';
  @override String get usernameEmail => 'Benutzername / E-Mail';
  @override String get password => 'Passwort';
  @override String get passwordSaved => 'Passwort gespeichert!';
  @override String get editPasswordTitle => 'Passwort bearbeiten';
  @override String get passwordUpdated => 'Passwort aktualisiert!';
  @override String get update => 'Aktualisieren';
  @override String get passwordManager => 'Passwort-Manager';
  @override String get showHidePasswords => 'Passwörter ein-/ausblenden';
  @override String get noPasswordsYet => 'Noch keine Passwörter gespeichert';
  @override String get addPasswordButton => 'Tippen Sie auf +, um ein Passwort hinzuzufügen';
  @override String get copied => 'kopiert!';
  @override String get edit => 'Bearbeiten';

  // Galerie
  @override String get noFilesYet => 'Noch keine Dateien';
  @override String get addFileHint => 'Tippen Sie auf +, um Fotos oder Dokumente hinzuzufügen';
  @override String get takePhoto => 'Foto aufnehmen';
  @override String get chooseFromGallery => 'Aus Galerie auswählen';
  @override String get addDocument => 'Dokument hinzufügen (PDF, Word, Excel)';
  @override String get newAlbum => 'Neues Album';
  @override String get albumName => 'Albumname';
  @override String get create => 'Erstellen';
  @override String get selectAlbum => 'Album auswählen';
  @override String get fileAdded => 'Datei hinzugefügt!';
  @override String get fileDeleted => 'Datei gelöscht!';
  @override String get allFiles => 'Alle';
  @override String get defaultAlbum => 'Standard';
    @override String get chatTitle => 'DartexAjanda AI (Sprache)';
  @override String get chatHint => 'Nachricht schreiben oder sprechen...';
  @override String get clearChatTitle => 'Chat löschen';
  @override String get clearChatMessage => 'Sind Sie sicher, dass Sie den Verlauf löschen möchten?';
  @override String get microphonePermissionDenied => '❌ Mikrofonberechtigung erforderlich.';
  @override String get allNotesDeleted => '✅ Alle Notizen gelöscht.';
  @override String get backupCreated => '✅ Backup im Download-Ordner gespeichert.';
  @override String get backupRestored => '✅ Backup wiederhergestellt. Neustart...';
  @override String get themeChanged => '✅ Design geändert. Neustart...';
  @override String get storagePermissionRequired => '❌ Speicherberechtigung erforderlich.';
  @override String get backupFileNotFound => '❌ Backup-Datei nicht gefunden.';
  @override String get apiError => 'API-Fehler';
  @override String get connectionError => 'Verbindungsfehler';
  @override String passwordSavedFor(String site) => '✅ Passwort für $site gespeichert.';
  @override String calendarEventAdded(String title, String dateStr, String timeStr) => '✅ Kalenderereignis hinzugefügt: $title ($dateStr $timeStr)';
  // Giriş ekranı
  @override String get enterPin => 'PIN eingeben';
  @override String get signIn => 'Anmelden';
  @override String get useFingerprint => 'Fingerabdruck verwenden';
  @override String get retry => 'Wiederholen';
  @override String get pinLogin => 'Mit PIN anmelden';
  @override String get welcome => 'Willkommen';
  @override String get setPinDescription => 'Legen Sie eine 4-stellige PIN fest, um auf die App zuzugreifen.';
  @override String get newPin => 'Neue PIN';
  @override String get confirmPin => 'PIN bestätigen';
  @override String get pinFourDigitError => 'PIN muss 4-stellig sein.';
  @override String get pinMismatchError => 'PINs stimmen nicht überein.';}