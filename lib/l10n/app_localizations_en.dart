// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override String get appTitle => 'DartexAjanda';
  @override String get calendar => 'Calendar';
  @override String get notes => 'Notes';
  @override String get vault => 'Vault';
  @override String get gallery => 'Gallery';
  @override String get chat => 'Chat';
  @override String get settings => 'Settings';
  @override String get save => 'Save';
  @override String get delete => 'Delete';

  @override String get security => 'SECURITY';
  @override String get appPassword => 'App Password';
  @override String get biometricLock => 'Biometric Lock';
  @override String get ads => 'ADS';
  @override String get removeAds => 'Remove Ads';
  @override String get adsRemoved => 'Ads Removed';
  @override String get adsRemovedSubtitle => 'The app is ad-free.';
  @override String get backup => 'BACKUP';
  @override String get backupToDevice => 'Save / Share Backup';
  @override String get restoreFromBackup => 'Restore from Backup';
  @override String get preferences => 'PREFERENCES';
  @override String get darkTheme => 'Dark Theme';
  @override String get appLanguage => 'App Language';
  @override String get about => 'ABOUT';
  @override String get sendFeedback => 'Send Feedback';
  @override String get shareApp => 'Share App';
  @override String get privacyPolicy => 'Privacy Policy';
  @override String get appInfo => 'App Info';
  @override String get languageDialogTitle => 'App Language';
  @override String get close => 'Close';

  @override String get weeklyAgenda => 'Weekly Agenda';
  @override String get noNoteFound => 'No notes found.';
  @override String get newReminder => 'New Reminder';
  @override String get editReminder => 'Edit';
  @override String get yourNote => 'Your note...';
  @override String get selectTime => 'Select Time';
  @override String get cancel => 'Cancel';
  @override String get deleteConfirm => 'Delete Confirmation';
  @override String get deleteConfirmMessage => 'Are you sure you want to delete this note?';
  @override String get giveUp => 'Give up';

  @override String weekDay(int day) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[day];
  }

  @override String month(int month) {
    const months = ['January', 'February', 'March', 'April', 'May', 'June',
                    'July', 'August', 'September', 'October', 'November', 'December'];
    return months[month - 1];
  }

  @override String get noRemindersYet => 'No reminders added yet';
  @override String get addReminderFromCalendar => 'Add reminders from the calendar page';
  @override String get reminders => 'reminders';

  @override String get addPasswordTitle => 'Add Password';
  @override String get siteAppName => 'Site / App Name';
  @override String get usernameEmail => 'Username / Email';
  @override String get password => 'Password';
  @override String get passwordSaved => 'Password saved!';
  @override String get editPasswordTitle => 'Edit Password';
  @override String get passwordUpdated => 'Password updated!';
  @override String get update => 'Update';
  @override String get passwordManager => 'Password Manager';
  @override String get showHidePasswords => 'Show/Hide Passwords';
  @override String get noPasswordsYet => 'No passwords saved yet';
  @override String get addPasswordButton => 'Tap + to add a password';
  @override String get copied => 'copied!';
  @override String get edit => 'Edit';

  // Gallery
  @override String get noFilesYet => 'No files yet';
  @override String get addFileHint => 'Tap + to add photos or documents';
  @override String get takePhoto => 'Take Photo';
  @override String get chooseFromGallery => 'Choose from Gallery';
  @override String get addDocument => 'Add Document (PDF, Word, Excel)';
  @override String get newAlbum => 'New Album';
  @override String get albumName => 'Album name';
  @override String get create => 'Create';
  @override String get selectAlbum => 'Select Album';
  @override String get fileAdded => 'File added!';
  @override String get fileDeleted => 'File deleted!';
  @override String get allFiles => 'All';
  @override String get defaultAlbum => 'Default';
    @override String get chatTitle => 'DartexAjanda AI (Voice)';
  @override String get chatHint => 'Type or speak your message...';
  @override String get clearChatTitle => 'Clear Chat';
  @override String get clearChatMessage => 'Are you sure you want to clear history?';
  @override String get microphonePermissionDenied => '❌ Microphone permission required.';
  @override String get allNotesDeleted => '✅ All notes deleted.';
  @override String get backupCreated => '✅ Backup saved to Downloads folder.';
  @override String get backupRestored => '✅ Backup restored. Restarting...';
  @override String get themeChanged => '✅ Theme changed. Restarting...';
  @override String get storagePermissionRequired => '❌ Storage permission required.';
  @override String get backupFileNotFound => '❌ Backup file not found.';
  @override String get apiError => 'API Error';
  @override String get connectionError => 'Connection Error';
  @override String passwordSavedFor(String site) => '✅ Password saved for $site.';
  @override String calendarEventAdded(String title, String dateStr, String timeStr) => '✅ Calendar event added: $title ($dateStr $timeStr)';
  // Giriş ekranı
  @override String get enterPin => 'Enter PIN';
  @override String get signIn => 'Sign In';
  @override String get useFingerprint => 'Use Fingerprint';
  @override String get retry => 'Retry';
  @override String get pinLogin => 'Sign in with PIN';
  @override String get welcome => 'Welcome';
  @override String get setPinDescription => 'Create a 4-digit PIN to access the app.';
  @override String get newPin => 'New PIN';
  @override String get confirmPin => 'Confirm PIN';
  @override String get pinFourDigitError => 'PIN must be 4 digits.';
  @override String get pinMismatchError => 'PINs do not match.';}