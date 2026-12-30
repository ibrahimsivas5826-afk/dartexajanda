/// 1.1.0 ile eklenen metinler (4 dil). BuildContext gerektirmez; bu yüzden
/// bildirimlerde ve arka planda da kullanılabilir.
library;

/// Uygulama dili; açılışta ve dil değişince ayarlanır.
String appLang = 'tr';

const List<String> _langs = ['tr', 'en', 'de', 'ru'];

String tr(String key, [Map<String, Object> args = const {}]) {
  final row = _t[key];
  if (row == null) return key;
  final i = _langs.indexOf(appLang);
  var s = row[i < 0 ? 0 : i];
  args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}

const Map<String, List<String>> _t = {
  // Genel
  'undo': ['Geri al', 'Undo', 'Rückgängig', 'Отменить'],
  'open_settings': ['Ayarları aç', 'Open settings', 'Einstellungen öffnen', 'Открыть настройки'],
  'fix': ['Düzelt', 'Fix', 'Beheben', 'Исправить'],
  'today': ['Bugün', 'Today', 'Heute', 'Сегодня'],
  'tomorrow': ['Yarın', 'Tomorrow', 'Morgen', 'Завтра'],
  'search': ['Ara', 'Search', 'Suchen', 'Поиск'],
  'error': ['Hata: {e}', 'Error: {e}', 'Fehler: {e}', 'Ошибка: {e}'],
  'close_btn': ['Kapat', 'Close', 'Schließen', 'Закрыть'],

  // Hatırlatıcı düzenleyici
  'reminder_title': ['Ne hatırlatılsın?', 'What to remember?', 'Woran erinnern?', 'О чём напомнить?'],
  'reminder_note': ['Açıklama (isteğe bağlı)', 'Note (optional)', 'Notiz (optional)', 'Заметка (необязательно)'],
  'date': ['Tarih', 'Date', 'Datum', 'Дата'],
  'time': ['Saat', 'Time', 'Uhrzeit', 'Время'],
  'repeat': ['Tekrar', 'Repeat', 'Wiederholen', 'Повтор'],
  'repeat_none': ['Tekrar yok', 'Does not repeat', 'Keine Wiederholung', 'Без повтора'],
  'repeat_daily': ['Her gün', 'Every day', 'Täglich', 'Каждый день'],
  'repeat_weekdays': ['Hafta içi her gün', 'Every weekday', 'Jeden Werktag', 'По будням'],
  'repeat_weekly': ['Her hafta', 'Every week', 'Wöchentlich', 'Каждую неделю'],
  'repeat_monthly': ['Her ay', 'Every month', 'Monatlich', 'Каждый месяц'],
  'repeat_yearly': ['Her yıl', 'Every year', 'Jährlich', 'Каждый год'],
  'before': ['Önceden haber ver', 'Notify in advance', 'Vorher erinnern', 'Напомнить заранее'],
  'before_0': ['Yok', 'None', 'Nein', 'Нет'],
  'before_5': ['5 dakika önce', '5 minutes before', '5 Minuten vorher', 'За 5 минут'],
  'before_10': ['10 dakika önce', '10 minutes before', '10 Minuten vorher', 'За 10 минут'],
  'before_30': ['30 dakika önce', '30 minutes before', '30 Minuten vorher', 'За 30 минут'],
  'before_60': ['1 saat önce', '1 hour before', '1 Stunde vorher', 'За 1 час'],
  'before_1440': ['1 gün önce', '1 day before', '1 Tag vorher', 'За 1 день'],
  'alarm': ['Alarm gibi çal', 'Ring like an alarm', 'Wie ein Wecker klingeln', 'Звонить как будильник'],
  'alarm_hint': [
    'Siz bakana kadar susmaz; alarm ses seviyesini kullanır.',
    'Keeps ringing until you react; uses the alarm volume.',
    'Klingelt, bis Sie reagieren; nutzt die Weckerlautstärke.',
    'Звонит, пока вы не ответите; громкость будильника.',
  ],
  'past_time': [
    'Seçilen saat geçmişte kaldığı için bildirim gelmeyecek.',
    'The selected time is in the past, so there will be no notification.',
    'Die gewählte Zeit liegt in der Vergangenheit, es kommt keine Benachrichtigung.',
    'Выбранное время уже прошло, уведомления не будет.',
  ],
  'saved_for': ['Hatırlatıcı kuruldu: {w}', 'Reminder set: {w}', 'Erinnerung gesetzt: {w}', 'Напоминание установлено: {w}'],
  'delete_repeat_msg': [
    'Bu hatırlatıcı tekrarlıyor. Silerseniz tüm tekrarları kaldırılır.',
    'This reminder repeats. Deleting it removes all repetitions.',
    'Diese Erinnerung wiederholt sich. Beim Löschen werden alle Wiederholungen entfernt.',
    'Это напоминание повторяется. Будут удалены все повторы.',
  ],
  'reminder_deleted': ['Hatırlatıcı silindi', 'Reminder deleted', 'Erinnerung gelöscht', 'Напоминание удалено'],

  // Bildirimler
  'ch_reminders': ['Hatırlatıcılar', 'Reminders', 'Erinnerungen', 'Напоминания'],
  'ch_alarm': ['Alarm gibi çalan hatırlatıcılar', 'Alarm-style reminders', 'Erinnerungen mit Weckton', 'Напоминания-будильники'],
  'ch_summary': ['Sabah özeti', 'Morning summary', 'Morgenübersicht', 'Утренняя сводка'],
  'act_done': ['Tamamlandı', 'Done', 'Erledigt', 'Готово'],
  'act_snooze10': ['10 dk ertele', 'Snooze 10 min', '10 Min. später', 'Через 10 мин'],
  'act_snooze60': ['1 saat ertele', 'Snooze 1 hour', '1 Std. später', 'Через 1 час'],
  'n_now': ['Şimdi, saat {t}', 'Now, {t}', 'Jetzt, {t}', 'Сейчас, {t}'],
  'n_lead': ['{b} hatırlatma: saat {t}', '{b}: at {t}', '{b}: um {t}', '{b}: в {t}'],
  'n_snoozed': ['Ertelenen hatırlatıcı', 'Snoozed reminder', 'Verschobene Erinnerung', 'Отложенное напоминание'],
  'n_summary': ['Bugün {n} hatırlatıcınız var', 'You have {n} reminders today', 'Heute {n} Erinnerungen', 'Напоминаний на сегодня: {n}'],
  'notif_off_banner': [
    'Bildirimler kapalı, hatırlatıcılar çalmayacak.',
    'Notifications are off, reminders will not ring.',
    'Benachrichtigungen sind aus, Erinnerungen klingeln nicht.',
    'Уведомления выключены, напоминания не сработают.',
  ],

  // Bildirim ayarları
  'notif_header': ['BİLDİRİMLER', 'NOTIFICATIONS', 'BENACHRICHTIGUNGEN', 'УВЕДОМЛЕНИЯ'],
  'notif_settings': ['Bildirim ayarları ve kontrolü', 'Notification settings & check', 'Benachrichtigungen prüfen', 'Настройка и проверка уведомлений'],
  'chk_perm': ['Bildirim izni', 'Notification permission', 'Benachrichtigungen erlaubt', 'Разрешение на уведомления'],
  'chk_perm_no': ['Kapalı. Hatırlatıcılar hiç görünmez.', 'Off. Reminders will never appear.', 'Aus. Erinnerungen erscheinen nicht.', 'Выключено. Напоминания не появятся.'],
  'chk_exact': ['Tam zamanında çalma', 'Exact timing', 'Exakte Uhrzeit', 'Точное время'],
  'chk_exact_no': ['Kapalı. Hatırlatıcılar gecikebilir.', 'Off. Reminders may be late.', 'Aus. Erinnerungen können sich verspäten.', 'Выключено. Возможны задержки.'],
  'chk_batt': ['Pil kısıtlaması', 'Battery restriction', 'Akkubeschränkung', 'Ограничение батареи'],
  'chk_batt_no': [
    'Telefon bu uygulamayı arka planda kısıtlıyor.',
    'The phone restricts this app in the background.',
    'Das Telefon schränkt die App im Hintergrund ein.',
    'Телефон ограничивает приложение в фоне.',
  ],
  'chk_batt_opt': [
    'Pil tasarrufu açık. Bildirim gecikirse uygulamayı pil kısıtlamasından çıkarın.',
    'Battery saving is on. If reminders are late, exclude this app.',
    'Akkusparen ist an. Bei Verspätung die App ausnehmen.',
    'Экономия батареи включена. При задержках исключите приложение.',
  ],
  'chk_ok': ['Sorun yok', 'OK', 'In Ordnung', 'Всё в порядке'],
  'samsung_hint': [
    'Samsung telefonda: "Düzelt"e basınca açılan listede "+" ile DartexAjanda\'yı "Hiçbir zaman uyku moduna geçmeyen uygulamalar"a ekleyin.',
    'On Samsung phones: tap "Fix" and add DartexAjanda to "Never sleeping apps" with "+".',
    'Samsung: „Beheben“ antippen und DartexAjanda mit „+“ zu „Nie schlafende Apps“ hinzufügen.',
    'Samsung: нажмите «Исправить» и добавьте DartexAjanda в «Приложения, не переходящие в спящий режим».',
  ],
  'test_now': ['Deneme bildirimi gönder', 'Send a test notification', 'Testbenachrichtigung senden', 'Отправить тест'],
  'test_10s': ['10 saniye sonra dene (ekranı kapatın)', 'Test in 10 seconds (lock the screen)', 'Test in 10 Sekunden (Bildschirm sperren)', 'Тест через 10 секунд (заблокируйте экран)'],
  'test_title': ['Bildirimler çalışıyor', 'Notifications work', 'Benachrichtigungen funktionieren', 'Уведомления работают'],
  'test_body': ['Hatırlatıcılarınız böyle görünecek.', 'Your reminders will look like this.', 'So sehen Ihre Erinnerungen aus.', 'Так будут выглядеть напоминания.'],
  'test_wait': ['10 saniye içinde bildirim gelmeli.', 'A notification should arrive in 10 seconds.', 'In 10 Sekunden sollte eine Benachrichtigung kommen.', 'Уведомление придёт через 10 секунд.'],
  'pending': ['Kurulu bildirim: {n}', 'Scheduled notifications: {n}', 'Geplante Benachrichtigungen: {n}', 'Запланировано уведомлений: {n}'],
  'summary': ['Sabah özeti', 'Morning summary', 'Morgenübersicht', 'Утренняя сводка'],
  'summary_hint': ['O günün hatırlatıcılarını tek bildirimde gösterir', 'Shows the day\'s reminders in one notification', 'Zeigt die Erinnerungen des Tages zusammen', 'Все напоминания дня в одном уведомлении'],
  'summary_time': ['Özet saati', 'Summary time', 'Uhrzeit der Übersicht', 'Время сводки'],
  'sync_cal': ['Telefon takvimine de ekle', 'Also add to phone calendar', 'Auch in den Telefonkalender', 'Добавлять в календарь телефона'],
  'sync_cal_hint': ['Yeni hatırlatıcılar telefonun kendi takviminde de görünür', 'New reminders also appear in the phone calendar', 'Neue Erinnerungen erscheinen auch im Telefonkalender', 'Новые напоминания видны и в календаре телефона'],

  // Notlar
  'sec_overdue': ['GECİKEN', 'OVERDUE', 'ÜBERFÄLLIG', 'ПРОСРОЧЕНО'],
  'sec_today': ['BUGÜN', 'TODAY', 'HEUTE', 'СЕГОДНЯ'],
  'sec_upcoming': ['YAKLAŞAN', 'UPCOMING', 'DEMNÄCHST', 'ПРЕДСТОЯЩИЕ'],
  'sec_done': ['TAMAMLANAN', 'COMPLETED', 'ERLEDIGT', 'ВЫПОЛНЕНО'],
  'nothing_found': ['Sonuç bulunamadı', 'Nothing found', 'Nichts gefunden', 'Ничего не найдено'],

  // Alınacaklar
  'shopping': ['Alınacaklar', 'Shopping', 'Einkauf', 'Покупки'],
  'shop_add_hint': ['2 kg domates, süt, ekmek...', '2 kg tomatoes, milk, bread...', '2 kg Tomaten, Milch, Brot...', '2 кг помидоров, молоко, хлеб...'],
  'shop_empty': ['Liste boş', 'The list is empty', 'Die Liste ist leer', 'Список пуст'],
  'shop_empty_hint': ['Virgülle ayırarak birden fazla ürün ekleyebilirsiniz', 'Separate items with commas to add several at once', 'Mehrere Artikel mit Komma trennen', 'Можно добавить несколько товаров через запятую'],
  'shop_bought': ['ALINANLAR ({n})', 'BOUGHT ({n})', 'GEKAUFT ({n})', 'КУПЛЕНО ({n})'],
  'shop_left': ['{n} ürün kaldı', '{n} items left', 'Noch {n} Artikel', 'Осталось: {n}'],
  'shop_all_done': ['Hepsi alındı', 'All done', 'Alles erledigt', 'Всё куплено'],
  'shop_clear_bought': ['Alınanları temizle', 'Clear bought items', 'Gekaufte entfernen', 'Убрать купленное'],
  'shop_uncheck': ['Tüm işaretleri kaldır', 'Uncheck all', 'Alle Haken entfernen', 'Снять все отметки'],
  'shop_share': ['Listeyi gönder', 'Share list', 'Liste teilen', 'Поделиться списком'],
  'shop_remind': ['Hatırlatıcı kur', 'Set a reminder', 'Erinnerung setzen', 'Поставить напоминание'],
  'shop_new_list': ['Yeni liste', 'New list', 'Neue Liste', 'Новый список'],
  'shop_rename': ['Listenin adını değiştir', 'Rename list', 'Liste umbenennen', 'Переименовать список'],
  'shop_delete_list': ['Listeyi sil', 'Delete list', 'Liste löschen', 'Удалить список'],
  'shop_delete_msg': ['"{l}" listesi ve içindekiler silinecek.', 'The list "{l}" and its items will be deleted.', 'Die Liste „{l}“ wird gelöscht.', 'Список «{l}» будет удалён.'],
  'shop_list_name': ['Liste adı', 'List name', 'Listenname', 'Название списка'],
  'shop_default': ['Market', 'Groceries', 'Supermarkt', 'Продукты'],
  'shop_item': ['Ürün', 'Item', 'Artikel', 'Товар'],
  'shop_qty': ['Miktar', 'Quantity', 'Menge', 'Количество'],
  'shop_removed': ['{i} silindi', '{i} removed', '{i} entfernt', 'Удалено: {i}'],
  'shop_nothing': ['Gönderilecek ürün yok', 'Nothing to share', 'Nichts zu teilen', 'Нечего отправлять'],
  'shop_frequent': ['Sık aldıklarınız', 'Frequent items', 'Häufig gekauft', 'Частые покупки'],

  // Kilit ekranı
  'pin_wrong': ['Hatalı PIN. Tekrar deneyin.', 'Wrong PIN. Try again.', 'Falsche PIN. Erneut versuchen.', 'Неверный PIN. Попробуйте снова.'],
  'pin_wait': ['Çok fazla hatalı deneme. {s} sn sonra tekrar deneyin.', 'Too many attempts. Try again in {s} s.', 'Zu viele Versuche. In {s} s erneut versuchen.', 'Слишком много попыток. Повторите через {s} с.'],
  'bio_reason': ['Uygulamaya erişmek için kimliğinizi doğrulayın', 'Verify your identity to open the app', 'Bestätigen Sie Ihre Identität', 'Подтвердите личность для входа'],

  // Kasa ve galeri
  'pw_delete_msg': ['Bu şifreyi silmek istediğinize emin misiniz?', 'Delete this password?', 'Dieses Passwort löschen?', 'Удалить этот пароль?'],
  'pw_deleted': ['Şifre silindi!', 'Password deleted!', 'Passwort gelöscht!', 'Пароль удалён!'],
  'pw_copied': ['Şifre kopyalandı! (30 sn sonra panodan silinir)', 'Password copied! (cleared after 30 s)', 'Passwort kopiert! (wird nach 30 s gelöscht)', 'Пароль скопирован! (удалится через 30 с)'],
  'file_missing': ['Dosya bulunamadı.', 'File not found.', 'Datei nicht gefunden.', 'Файл не найден.'],
  'share_failed': ['Paylaşılamadı: {e}', 'Could not share: {e}', 'Teilen fehlgeschlagen: {e}', 'Не удалось отправить: {e}'],
  'send': ['Gönder', 'Send', 'Senden', 'Отправить'],

  // Ayarlar
  'ads_done': ['Reklamlar başarıyla kaldırıldı!', 'Ads removed!', 'Werbung entfernt!', 'Реклама отключена!'],
  'iap_only_play': ['Satın alma yalnızca Google Play\'deki resmî sürümde geçerlidir.', 'Purchases work only in the official Google Play version.', 'Käufe nur in der offiziellen Google-Play-Version.', 'Покупки доступны только в версии из Google Play.'],
  'store_na': ['Mağaza kullanılamıyor.', 'Store unavailable.', 'Store nicht verfügbar.', 'Магазин недоступен.'],
  'product_na': ['Ürün bulunamadı.', 'Product not found.', 'Produkt nicht gefunden.', 'Товар не найден.'],
  'backup_ready': ['Yedek hazır. Kaydetmek istediğiniz yeri seçin.', 'Backup ready. Choose where to save it.', 'Backup bereit. Speicherort wählen.', 'Копия готова. Выберите, куда сохранить.'],
  'backup_err': ['Yedekleme hatası: {e}', 'Backup error: {e}', 'Backup-Fehler: {e}', 'Ошибка копирования: {e}'],
  'restore': ['Geri Yükle', 'Restore', 'Wiederherstellen', 'Восстановить'],
  'restore_msg': [
    'Seçtiğiniz yedek, şu anki notlarınızın ve listelerinizin üzerine yazılacak. Devam edilsin mi?',
    'The selected backup will overwrite your current notes and lists. Continue?',
    'Das Backup überschreibt Ihre aktuellen Notizen und Listen. Fortfahren?',
    'Копия заменит текущие заметки и списки. Продолжить?',
  ],
  'restore_bad': ['Bu bir DartexAjanda yedeği değil.', 'This is not a DartexAjanda backup.', 'Das ist kein DartexAjanda-Backup.', 'Это не копия DartexAjanda.'],
  'restore_ok': ['Veriler geri yüklendi, hatırlatıcılar yeniden kuruldu.', 'Data restored and reminders rescheduled.', 'Daten wiederhergestellt, Erinnerungen neu geplant.', 'Данные восстановлены, напоминания установлены заново.'],
  'restore_err': ['Geri yükleme hatası: {e}', 'Restore error: {e}', 'Fehler beim Wiederherstellen: {e}', 'Ошибка восстановления: {e}'],
  'backup_scope': [
    'Yedek; hatırlatıcıları ve alınacaklar listelerini içerir. Şifre kasası ve galeri dosyaları yedeğe girmez.',
    'The backup contains reminders and shopping lists. The password vault and gallery files are not included.',
    'Das Backup enthält Erinnerungen und Einkaufslisten, nicht aber Passwörter und Galerie.',
    'Копия содержит напоминания и списки покупок. Пароли и файлы галереи не входят.',
  ],
  'fb_subject': ['DartexAjanda Geri Bildirim', 'DartexAjanda Feedback', 'DartexAjanda Feedback', 'Отзыв о DartexAjanda'],
  'fb_body': ['Uygulama hakkındaki düşünceleriniz:', 'Your thoughts about the app:', 'Ihre Meinung zur App:', 'Ваше мнение о приложении:'],
  'mail_na': ['E-posta uygulaması bulunamadı!', 'No email app found!', 'Keine E-Mail-App gefunden!', 'Почтовое приложение не найдено!'],
  'share_app_text': ['DartexAjanda uygulamasını dene: {u}', 'Try DartexAjanda: {u}', 'Probiere DartexAjanda: {u}', 'Попробуйте DartexAjanda: {u}'],
  'full_text': ['Tam metin', 'Full text', 'Volltext', 'Полный текст'],
  'privacy_text': [
    '• Notlarınız, hatırlatıcılarınız, alınacaklar listeleriniz, şifre kasanız ve galeri dosyalarınız yalnızca cihazınızda saklanır; bize gönderilmez.\n\n• "Telefon takvimine de ekle" açıksa hatırlatıcılar telefonunuzun takvimine de yazılır.\n\n• Reklamlar etkinleştirildiğinde Google AdMob reklam kimliğinizi kullanabilir.\n\n• Yedek dosyasını siz oluşturur ve istediğiniz yere kaydedersiniz; şifrelenmez, güvenli bir yerde saklayın.\n\n• Uygulamayı silerseniz cihazdaki tüm verileriniz de silinir.',
    '• Your notes, reminders, shopping lists, password vault and gallery files are stored only on your device and are not sent to us.\n\n• If "Also add to phone calendar" is on, reminders are also written to your phone calendar.\n\n• When ads are enabled, Google AdMob may use your advertising ID.\n\n• You create the backup file and choose where to save it; it is not encrypted, so keep it safe.\n\n• Uninstalling the app deletes all data on the device.',
    '• Notizen, Erinnerungen, Einkaufslisten, Passwörter und Galerie bleiben nur auf Ihrem Gerät und werden nicht an uns gesendet.\n\n• Wenn „Auch in den Telefonkalender“ aktiv ist, werden Erinnerungen dort eingetragen.\n\n• Bei aktivierter Werbung kann Google AdMob Ihre Werbe-ID nutzen.\n\n• Das Backup erstellen und speichern Sie selbst; es ist nicht verschlüsselt.\n\n• Beim Deinstallieren werden alle Daten auf dem Gerät gelöscht.',
    '• Заметки, напоминания, списки покупок, пароли и файлы галереи хранятся только на вашем устройстве и не отправляются нам.\n\n• Если включено «Добавлять в календарь телефона», напоминания записываются и туда.\n\n• При включённой рекламе Google AdMob может использовать рекламный идентификатор.\n\n• Резервную копию создаёте и сохраняете вы; она не зашифрована.\n\n• При удалении приложения все данные на устройстве удаляются.',
  ],
  'version': ['Sürüm: {v}', 'Version: {v}', 'Version: {v}', 'Версия: {v}'],
  'developer': ['Geliştirici: Halil İbrahim Şimşek', 'Developer: Halil İbrahim Şimşek', 'Entwickler: Halil İbrahim Şimşek', 'Разработчик: Halil İbrahim Şimşek'],
  'tagline': ['Kişisel organizasyon asistanınız', 'Your personal organizer', 'Ihr persönlicher Organizer', 'Ваш личный органайзер'],
  'pin_new_hint': ['Yeni şifre (4 haneli)', 'New PIN (4 digits)', 'Neue PIN (4 Ziffern)', 'Новый PIN (4 цифры)'],
  'pin_again_hint': ['Şifreyi tekrar girin', 'Repeat the PIN', 'PIN wiederholen', 'Повторите PIN'],
  'pin_len': ['Şifre 4 rakam olmalı!', 'PIN must be 4 digits!', 'PIN muss 4 Ziffern haben!', 'PIN должен состоять из 4 цифр!'],
  'pin_mismatch': ['Şifreler uyuşmuyor!', 'PINs do not match!', 'PINs stimmen nicht überein!', 'PIN не совпадают!'],
  'pin_changed': ['Şifre değiştirildi!', 'PIN changed!', 'PIN geändert!', 'PIN изменён!'],
};
