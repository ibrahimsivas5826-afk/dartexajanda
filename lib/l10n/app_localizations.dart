import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_tr.dart';

abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('ru'),
    Locale('tr')
  ];

  String get appTitle;
  String get calendar;
  String get notes;
  String get vault;
  String get gallery;
  String get chat;
  String get settings;
  String get save;
  String get delete;

  String get security;
  String get appPassword;
  String get biometricLock;
  String get ads;
  String get removeAds;
  String get adsRemoved;
  String get adsRemovedSubtitle;
  String get backup;
  String get backupToDevice;
  String get restoreFromBackup;
  String get preferences;
  String get darkTheme;
  String get appLanguage;
  String get about;
  String get sendFeedback;
  String get shareApp;
  String get privacyPolicy;
  String get appInfo;
  String get languageDialogTitle;
  String get close;

  String get weeklyAgenda;
  String get noNoteFound;
  String get newReminder;
  String get editReminder;
  String get yourNote;
  String get selectTime;
  String get cancel;
  String get deleteConfirm;
  String get deleteConfirmMessage;
  String get giveUp;

  String weekDay(int day);
  String month(int month);

  String get noRemindersYet;
  String get addReminderFromCalendar;
  String get reminders;

  String get addPasswordTitle;
  String get siteAppName;
  String get usernameEmail;
  String get password;
  String get passwordSaved;
  String get editPasswordTitle;
  String get passwordUpdated;
  String get update;
  String get passwordManager;
  String get showHidePasswords;
  String get noPasswordsYet;
  String get addPasswordButton;
  String get copied;
  String get edit;

  String get noFilesYet;
  String get addFileHint;
  String get takePhoto;
  String get chooseFromGallery;
  String get addDocument;
  String get newAlbum;
  String get albumName;
  String get create;
  String get selectAlbum;
  String get fileAdded;
  String get fileDeleted;
  String get allFiles;
  String get defaultAlbum;

  // Sohbet
  String get chatTitle;
  String get chatHint;
  String get clearChatTitle;
  String get clearChatMessage;
  String get microphonePermissionDenied;
  String get allNotesDeleted;
  String get backupCreated;
  String get backupRestored;
  String get themeChanged;
  String get storagePermissionRequired;
  String get backupFileNotFound;
  String get apiError;
  String passwordSavedFor(String site);
  String calendarEventAdded(String title, String dateStr, String timeStr);
  String get connectionError;

  // Giriş ekranı
  String get enterPin;
  String get signIn;
  String get useFingerprint;
  String get retry;
  String get pinLogin;
  String get welcome;
  String get setPinDescription;
  String get newPin;
  String get confirmPin;
  String get pinFourDigitError;
  String get pinMismatchError;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'ru', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  switch (locale.languageCode) {
    case 'de': return AppLocalizationsDe();
    case 'en': return AppLocalizationsEn();
    case 'ru': return AppLocalizationsRu();
    case 'tr': return AppLocalizationsTr();
  }
  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale".');
}