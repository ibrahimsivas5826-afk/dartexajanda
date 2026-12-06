// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override String get appTitle => 'DartexAjanda';
  @override String get calendar => 'Календарь';
  @override String get notes => 'Заметки';
  @override String get vault => 'Сейф';
  @override String get gallery => 'Галерея';
  @override String get chat => 'Чат';
  @override String get settings => 'Настройки';
  @override String get save => 'Сохранить';
  @override String get delete => 'Удалить';

  @override String get security => 'БЕЗОПАСНОСТЬ';
  @override String get appPassword => 'Пароль приложения';
  @override String get biometricLock => 'Биометрическая блокировка';
  @override String get ads => 'РЕКЛАМА';
  @override String get removeAds => 'Убрать рекламу';
  @override String get adsRemoved => 'Реклама убрана';
  @override String get adsRemovedSubtitle => 'Приложение без рекламы.';
  @override String get backup => 'РЕЗЕРВНОЕ КОПИРОВАНИЕ';
  @override String get backupToDevice => 'Сохранить / отправить копию';
  @override String get restoreFromBackup => 'Восстановить из копии';
  @override String get preferences => 'НАСТРОЙКИ';
  @override String get darkTheme => 'Тёмная тема';
  @override String get appLanguage => 'Язык приложения';
  @override String get about => 'О ПРИЛОЖЕНИИ';
  @override String get sendFeedback => 'Отправить отзыв';
  @override String get shareApp => 'Поделиться приложением';
  @override String get privacyPolicy => 'Политика конфиденциальности';
  @override String get appInfo => 'О приложении';
  @override String get languageDialogTitle => 'Язык приложения';
  @override String get close => 'Закрыть';

  @override String get weeklyAgenda => 'Еженедельник';
  @override String get noNoteFound => 'Нет заметок.';
  @override String get newReminder => 'Новое напоминание';
  @override String get editReminder => 'Редактировать';
  @override String get yourNote => 'Ваша заметка...';
  @override String get selectTime => 'Выберите время';
  @override String get cancel => 'Отмена';
  @override String get deleteConfirm => 'Подтверждение удаления';
  @override String get deleteConfirmMessage => 'Вы уверены, что хотите удалить эту заметку?';
  @override String get giveUp => 'Отказаться';

  @override String weekDay(int day) {
    const days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    return days[day];
  }

  @override String month(int month) {
    const months = ['Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
                    'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь'];
    return months[month - 1];
  }

  @override String get noRemindersYet => 'Напоминания еще не добавлены';
  @override String get addReminderFromCalendar => 'Добавьте напоминания со страницы календаря';
  @override String get reminders => 'напоминания';

  @override String get addPasswordTitle => 'Добавить пароль';
  @override String get siteAppName => 'Сайт / Приложение';
  @override String get usernameEmail => 'Имя пользователя / E-mail';
  @override String get password => 'Пароль';
  @override String get passwordSaved => 'Пароль сохранён!';
  @override String get editPasswordTitle => 'Редактировать пароль';
  @override String get passwordUpdated => 'Пароль обновлён!';
  @override String get update => 'Обновить';
  @override String get passwordManager => 'Менеджер паролей';
  @override String get showHidePasswords => 'Показать/Скрыть пароли';
  @override String get noPasswordsYet => 'Паролей пока нет';
  @override String get addPasswordButton => 'Нажмите +, чтобы добавить пароль';
  @override String get copied => 'скопировано!';
  @override String get edit => 'Редактировать';

  // Галерея
  @override String get noFilesYet => 'Нет файлов';
  @override String get addFileHint => 'Нажмите +, чтобы добавить фото или документы';
  @override String get takePhoto => 'Сделать фото';
  @override String get chooseFromGallery => 'Выбрать из галереи';
  @override String get addDocument => 'Добавить документ (PDF, Word, Excel)';
  @override String get newAlbum => 'Новый альбом';
  @override String get albumName => 'Название альбома';
  @override String get create => 'Создать';
  @override String get selectAlbum => 'Выбрать альбом';
  @override String get fileAdded => 'Файл добавлен!';
  @override String get fileDeleted => 'Файл удалён!';
  @override String get allFiles => 'Все';
  @override String get defaultAlbum => 'По умолчанию';
    @override String get chatTitle => 'DartexAjanda AI (Голос)';
  @override String get chatHint => 'Введите или произнесите сообщение...';
  @override String get clearChatTitle => 'Очистить чат';
  @override String get clearChatMessage => 'Вы уверены, что хотите очистить историю?';
  @override String get microphonePermissionDenied => '❌ Требуется разрешение микрофона.';
  @override String get allNotesDeleted => '✅ Все заметки удалены.';
  @override String get backupCreated => '✅ Резервная копия сохранена в папку Download.';
  @override String get backupRestored => '✅ Резервная копия восстановлена. Перезагрузка...';
  @override String get themeChanged => '✅ Тема изменена. Перезагрузка...';
  @override String get storagePermissionRequired => '❌ Требуется разрешение на доступ к хранилищу.';
  @override String get backupFileNotFound => '❌ Файл резервной копии не найден.';
  @override String get apiError => 'Ошибка API';
  @override String get connectionError => 'Ошибка подключения';
  @override String passwordSavedFor(String site) => '✅ Пароль для $site сохранён.';
  @override String calendarEventAdded(String title, String dateStr, String timeStr) => '✅ Событие добавлено: $title ($dateStr $timeStr)';
  // Giriş ekranı
  @override String get enterPin => 'Введите PIN';
  @override String get signIn => 'Войти';
  @override String get useFingerprint => 'Использовать отпечаток';
  @override String get retry => 'Повторить';
  @override String get pinLogin => 'Войти с PIN';
  @override String get welcome => 'Добро пожаловать';
  @override String get setPinDescription => 'Создайте 4-значный PIN для доступа к приложению.';
  @override String get newPin => 'Новый PIN';
  @override String get confirmPin => 'Подтвердите PIN';
  @override String get pinFourDigitError => 'PIN должен состоять из 4 цифр.';
  @override String get pinMismatchError => 'PIN не совпадают.';}