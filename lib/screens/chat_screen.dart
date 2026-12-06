import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/notification_service.dart';
import '../services/calendar_service.dart';
import '../services/backup_service.dart';
import '../config/app_config.dart';
import '../main.dart';
import '../l10n/app_localizations.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;

  final stt.SpeechToText _speechToText = stt.SpeechToText();
  bool _isListening = false;
  String _lastWords = '';

  static const String _apiUrl = AppConfig.aiUrl;
  final _storage = const FlutterSecureStorage();
  static const String _vaultStorageKey = 'saved_passwords_secure';

  @override
  void initState() {
    super.initState();
    _loadChatHistory();
    _initSpeech();
  }

  @override
  void dispose() {
    _speechToText.stop();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    try {
      await _speechToText.initialize();
    } catch (e) {
      debugPrint('Konuşma tanıma başlatılamadı: $e');
    }
    if (mounted) setState(() {});
  }

  String _speechLocaleId() {
    switch (Localizations.localeOf(context).languageCode) {
      case 'en': return 'en_US';
      case 'de': return 'de_DE';
      case 'ru': return 'ru_RU';
      default: return 'tr_TR';
    }
  }

  Future<void> _startListening() async {
    final hasPermission = await Permission.microphone.request();
    if (!hasPermission.isGranted) {
      final l10n = AppLocalizations.of(context);
      _addMsg(l10n?.microphonePermissionDenied ?? '❌ Mikrofon izni gerekli.');
      return;
    }
    if (!_speechToText.isAvailable) {
      _addMsg('Bu cihazda ses tanıma kullanılamıyor.');
      return;
    }
    await _speechToText.listen(
      onResult: (result) {
        setState(() {
          _lastWords = result.recognizedWords;
          _messageController.text = _lastWords;
          _messageController.selection = TextSelection.fromPosition(
            TextPosition(offset: _lastWords.length),
          );
        });
      },
      localeId: _speechLocaleId(),
    );
    setState(() => _isListening = true);
  }

  Future<void> _stopListening() async {
    await _speechToText.stop();
    setState(() => _isListening = false);
    if (_lastWords.isNotEmpty) {
      _sendMessage();
    }
  }

  Future<void> _loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedChat = prefs.getString('chat_history');
    if (savedChat != null) {
      final List<dynamic> decodedChat = jsonDecode(savedChat);
      setState(() {
        _messages.clear();
        for (var msg in decodedChat) {
          _messages.add(Map<String, String>.from(msg));
        }
      });
      _scrollToBottom();
    }
  }

  Future<void> _saveChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final start = _messages.length > 200 ? _messages.length - 200 : 0;
    await prefs.setString('chat_history', jsonEncode(_messages.sublist(start)));
  }

  Future<void> _clearChat() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('chat_history');
    setState(() => _messages.clear());
  }

  // ================== KOMUT İŞLEMLERİ ==================
  static const List<String> _questionStarts = [
    'nasıl', 'nasil', 'ne ', 'neden', 'niçin', 'niye', 'kaç', 'kac', 'kim', 'nerede',
    'nereye', 'hangi', 'mı ', 'mi ', 'mu ', 'mü ',
  ];

  bool _looksLikeQuestion(String text) {
    final lower = text.toLowerCase().trim();
    if (lower.contains('?')) return true;
    for (final q in _questionStarts) {
      if (lower.startsWith(q)) return true;
    }
    return false;
  }

  /// Şifre kaydetme komutu ise [site, kullanıcı, şifre] döndürür; değilse null.
  /// ÖNEMLİ: Yanlışlıkla normal cümleleri şifre sanmamak için kalıplar sıkıdır.
  List<String>? _parsePasswordCommand(String text) {
    final t = text.trim();
    const reserved = ['site', 'kullanıcı', 'kullanici', 'şifre', 'sifre'];

    // 1. "site kullanıcı şifre kaydet" (tam 3 kelime + kaydet)
    var m = RegExp(r'^(\S+)\s+(\S+)\s+(\S+)\s+kaydet$', caseSensitive: false).firstMatch(t);
    if (m != null && !reserved.contains(m.group(1)!.toLowerCase())) {
      return [m.group(1)!, m.group(2)!, m.group(3)!];
    }

    // 2. "site: x, kullanıcı adı: y, şifre: z"
    m = RegExp(r'site\s*(?:ad[ıi])?\s*[:;]\s*([^\s,;]+).*?kullan[ıi]c[ıi]\s*(?:ad[ıi])?\s*[:;]\s*([^\s,;]+).*?(?:şifre|sifre|password)\s*[:;]\s*(\S+)', caseSensitive: false).firstMatch(t);
    if (m != null) return [m.group(1)!, m.group(2)!, m.group(3)!];

    // 3. "site kullanıcı şifre şifre kaydet|ekle|sakla" (en sondaki 3 kelime + şifre kaydet)
    m = RegExp(r'^(\S+)\s+(\S+)\s+(\S+)\s+şifre\s*(?:kaydet|ekle|sakla)$', caseSensitive: false).firstMatch(t);
    if (m != null) return [m.group(1)!, m.group(2)!, m.group(3)!];

    // 4. "site için kullanıcı şifre şifresini kaydet" (şifre kelimesi zorunlu)
    m = RegExp(r'^(\S+)\s+için\s+(\S+)\s+(\S+)\s+(?:şifre|sifre|password)(?:si|yi|ni)?\s*(?:kaydet|ekle|sakla)?$', caseSensitive: false).firstMatch(t);
    if (m != null) return [m.group(1)!, m.group(2)!, m.group(3)!];

    // 5. "şifre: x, kullanıcı: y, site: z" (ters sıralı)
    m = RegExp(r'(?:şifre|sifre|password)\s*[:;]\s*([^\s,;]+).*?kullan[ıi]c[ıi]\s*(?:ad[ıi])?\s*[:;]\s*([^\s,;]+).*?site\s*[:;]\s*(\S+)', caseSensitive: false).firstMatch(t);
    if (m != null) return [m.group(3)!, m.group(2)!, m.group(1)!];

    return null;
  }

  /// Komut ise true döner (ve gereken cevabı ekler).
  bool _tryProcessCommand(String text) {
    final l10n = AppLocalizations.of(context);
    if (_tryCalendarCommand(text)) return true;

    if (RegExp(r'(tüm\s+)?notlar[ıi]\s*sil|notlar[ıi]\s*temizle|hatırlatıcılar[ıi]\s*sil', caseSensitive: false).hasMatch(text)) {
      _confirmDeleteAllNotes();
      return true;
    }

    if (RegExp(r'yedek\s*al|verileri\s*yedekle|backup\s*al', caseSensitive: false).hasMatch(text)) {
      _createBackup();
      _addMsg(l10n?.backupCreated ?? '✅ Yedek hazır. Kaydetmek istediğiniz yeri seçin.');
      return true;
    }

    if (RegExp(r'yedek(ten)?\s*(geri\s*)?yükle|restore', caseSensitive: false).hasMatch(text)) {
      _addMsg('Geri yüklemek için Ayarlar > "Yedekten Geri Yükle" bölümünü kullanın ve yedek dosyasını seçin.');
      return true;
    }

    if (RegExp(r'temay[ıi]\s*değiştir|karanlık\s*modu?\s*(aç|kapat)|aydınlık\s*modu?\s*(aç|kapat)|gece\s*modu', caseSensitive: false).hasMatch(text)) {
      _toggleTheme();
      _addMsg(l10n?.themeChanged ?? '✅ Tema değiştirildi. Uygulama yeniden başlatılıyor...');
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) DatexApp.restartApp(context);
      });
      return true;
    }

    return false;
  }

  Future<void> _confirmDeleteAllNotes() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n?.deleteConfirm ?? 'Silme Onayı'),
        content: const Text('TÜM hatırlatıcılar silinecek. Bu işlem geri alınamaz. Emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l10n?.giveUp ?? 'Vazgeç')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n?.delete ?? 'Sil', style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _deleteAllNotes();
      _addMsg(l10n?.allNotesDeleted ?? '✅ Tüm notlar silindi.');
    } else {
      _addMsg('Silme işlemi iptal edildi.');
    }
  }

  bool _tryCalendarCommand(String text) {
    final l10n = AppLocalizations.of(context);
    if (_looksLikeQuestion(text)) return false;

    TimeOfDay time = const TimeOfDay(hour: 12, minute: 0);
    String title = text.trim();
    bool hasTime = false;

    // Standart saat: "15:30" veya "15.30"
    final timePattern = RegExp(r'(?<![\d.])(\d{1,2})[:.](\d{2})(?![\d.])');
    var match = timePattern.firstMatch(title);
    if (match != null) {
      final h = int.parse(match.group(1)!);
      final mi = int.parse(match.group(2)!);
      if (h < 24 && mi < 60) {
        time = TimeOfDay(hour: h, minute: mi);
        title = title.replaceRange(match.start, match.end, '').trim();
        hasTime = true;
      }
    }

    // "3'te", "5'te" gibi tam saat ifadeleri
    if (!hasTime) {
      final exactHour = RegExp(r"(\d{1,2})'?te\b");
      match = exactHour.firstMatch(title);
      if (match != null && int.parse(match.group(1)!) < 24) {
        time = TimeOfDay(hour: int.parse(match.group(1)!), minute: 0);
        title = title.replaceRange(match.start, match.end, '').trim();
        hasTime = true;
      }
    }

    // "3 buçuk", "yarım" gibi ifadeler
    if (!hasTime) {
      final halfHour = RegExp(r"(\d{1,2})\s*(?:buçuk|otuz)");
      match = halfHour.firstMatch(title);
      if (match != null && int.parse(match.group(1)!) < 24) {
        time = TimeOfDay(hour: int.parse(match.group(1)!), minute: 30);
        title = title.replaceRange(match.start, match.end, '').trim();
        hasTime = true;
      }
    }

    // Tarih çıkar (tarih ifadesi başlıktan da temizlenir)
    final extracted = _extractDate(title);
    if (extracted == null) return false;
    final date = extracted.$1;
    title = extracted.$2;

    // Hatırlatma niyeti yoksa (ne saat ne "hatırlat/ekle" kelimesi) sohbet say.
    final hasIntent = RegExp(r'hatırlat|ekle|kaydet|not\s*al|randevu|toplantı|alarm', caseSensitive: false)
        .hasMatch(text);
    if (!hasTime && !hasIntent) return false;

    // Başlığı temizle
    title = title
        .replaceAll(RegExp(r'\bsaat\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'hatırlat(ıcı)?(\s*ekle)?|takvime\s*ekle|\bekle\b|\bkaydet\b|\bnot\s*al\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (title.isEmpty) {
      title = 'Hatırlatıcı';
    }

    final dateStr = '${date.day}.${date.month}.${date.year}';
    final timeStr = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

    _saveToCalendar(title, dateStr, timeStr);
    _addMsg(l10n?.calendarEventAdded(title, dateStr, timeStr) ?? '✅ Takvime eklendi: $title ($dateStr $timeStr)');
    return true;
  }

  /// Tarihi ve tarih ifadesi çıkarılmış metni döndürür.
  (DateTime, String)? _extractDate(String text) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lower = text.toLowerCase().trim();
    String cleanText = text;

    if (lower.contains('bugün') || lower.contains('bu gün')) {
      cleanText = cleanText.replaceAll(RegExp(r'bugün|bu gün', caseSensitive: false), '').trim();
      return (today, cleanText);
    }

    if (lower.contains('yarın') || lower.contains('yarin')) {
      cleanText = cleanText.replaceAll(RegExp(r'yarın|yarin', caseSensitive: false), '').trim();
      return (today.add(const Duration(days: 1)), cleanText);
    }

    final gunSonra = RegExp(r'(\d+)\s*gün\s*sonra', caseSensitive: false);
    final gunSonraMatch = gunSonra.firstMatch(cleanText);
    if (gunSonraMatch != null) {
      final days = int.parse(gunSonraMatch.group(1)!);
      cleanText = cleanText.replaceAll(gunSonra, '').trim();
      return (today.add(Duration(days: days)), cleanText);
    }

    if (lower.contains('önümüzdeki hafta')) {
      cleanText = cleanText.replaceAll(RegExp(r'önümüzdeki\s*hafta', caseSensitive: false), '').trim();
      return (today.add(const Duration(days: 7)), cleanText);
    }

    if (lower.contains('önümüzdeki ay')) {
      cleanText = cleanText.replaceAll(RegExp(r'önümüzdeki\s*ay', caseSensitive: false), '').trim();
      return (DateTime(now.year, now.month + 1, now.day), cleanText);
    }

    final ayGun = RegExp(r'(ocak|şubat|mart|nisan|mayıs|haziran|temmuz|ağustos|eylül|ekim|kasım|aralık)\w*\s*(\d{1,2})', caseSensitive: false);
    final ayGunMatch = ayGun.firstMatch(cleanText);
    if (ayGunMatch != null) {
      final ayAdi = ayGunMatch.group(1)!.toLowerCase();
      final gun = int.parse(ayGunMatch.group(2)!);
      const aylar = ['ocak', 'şubat', 'mart', 'nisan', 'mayıs', 'haziran', 'temmuz', 'ağustos', 'eylül', 'ekim', 'kasım', 'aralık'];
      final ayIndex = aylar.indexOf(ayAdi) + 1;
      if (ayIndex > 0 && gun > 0 && gun <= 31) {
        cleanText = cleanText.replaceAll(ayGun, '').trim();
        int year = now.year;
        if (ayIndex < now.month || (ayIndex == now.month && gun < now.day)) {
          year++;
        }
        return (DateTime(year, ayIndex, gun), cleanText);
      }
    }

    // Uzun isimler önce: "cumartesi" "cuma"dan, "pazartesi" "pazar"dan önce gelmeli.
    final gunIsmi = RegExp(r'(pazartesi|cumartesi|çarşamba|perşembe|salı|cuma|pazar)', caseSensitive: false);
    final gunIsmiMatch = gunIsmi.firstMatch(cleanText);
    if (gunIsmiMatch != null) {
      const gunler = ['pazartesi', 'salı', 'çarşamba', 'perşembe', 'cuma', 'cumartesi', 'pazar'];
      final targetIndex = gunler.indexOf(gunIsmiMatch.group(1)!.toLowerCase());
      if (targetIndex >= 0) {
        final hadNext = cleanText.toLowerCase().contains('önümüzdeki');
        cleanText = cleanText.replaceAll(RegExp(r'önümüzdeki', caseSensitive: false), '').replaceAll(gunIsmi, '').trim();
        int currentIndex = now.weekday - 1;
        int daysUntilTarget = (targetIndex - currentIndex + 7) % 7;
        if (daysUntilTarget == 0 && hadNext) {
          daysUntilTarget = 7;
        }
        return (today.add(Duration(days: daysUntilTarget)), cleanText);
      }
    }

    return null;
  }

  Future<void> _sendToAI(String userText) async {
    final l10n = AppLocalizations.of(context);
    try {
      final now = DateTime.now();
      final timeStr = '${now.hour}:${now.minute.toString().padLeft(2, '0')}';
      final dateStr = '${now.day} ${_getMonthName(now.month)} ${now.year}';

      final response = await http
          .post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "model": "llama-3.1-8b-instant",
          "messages": [
            {
              "role": "system",
              "content": "Sen ${AppConfig.appName} asistanısın. Kullanıcıyla samimi konuş. Bugün: $dateStr, saat: $timeStr."
            },
            {"role": "user", "content": userText}
          ],
        }),
      )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        _addMsg(data['choices'][0]['message']['content'].toString().trim());
      } else {
        _addMsg('${l10n?.apiError ?? "API hatası"}: ${response.statusCode}');
      }
    } catch (e) {
      _addMsg('${l10n?.connectionError ?? "Bağlantı sorunu"}: $e');
    }
  }

  String _getMonthName(int month) {
    const aylar = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
    return aylar[month - 1];
  }

  Future<void> _sendMessage() async {
    if (_isLoading) return;
    if (_messageController.text.trim().isEmpty) return;
    final userText = _messageController.text.trim();

    // Şifre komutuysa ekranda ve geçmişte şifre GÖRÜNMESİN (maskelenir).
    final pwd = _parsePasswordCommand(userText);
    final shownText = pwd != null ? '🔒 ${pwd[0]} için şifre kaydı (gizlendi)' : userText;

    setState(() {
      _messages.add({"role": "user", "content": shownText});
      _isLoading = true;
    });
    _messageController.clear();
    _lastWords = '';
    _scrollToBottom();

    try {
      if (pwd != null) {
        final l10n = AppLocalizations.of(context);
        await _saveToVault(pwd[0], pwd[1], pwd[2]);
        _addMsg(l10n?.passwordSavedFor(pwd[0]) ?? '✅ ${pwd[0]} için şifre kaydedildi.');
      } else {
        final wasCommand = _tryProcessCommand(userText);
        if (!wasCommand) await _sendToAI(userText);
      }
    } catch (e) {
      _addMsg('Hata: $e');
    }

    await _saveChatHistory();
    if (mounted) setState(() => _isLoading = false);
    _scrollToBottom();
  }

  void _addMsg(String text) {
    if (!mounted) return;
    setState(() => _messages.add({"role": "assistant", "content": text}));
    _scrollToBottom();
  }

  // ---------- MEVCUT FONKSİYONLAR ----------
  Future<void> _saveToVault(String site, String username, String password) async {
    String? data = await _storage.read(key: _vaultStorageKey);
    List items = data != null ? jsonDecode(data) as List : [];
    items.insert(0, {'site': site, 'username': username, 'password': password});
    await _storage.write(key: _vaultStorageKey, value: jsonEncode(items));
  }

  Future<void> _saveToCalendar(String title, String dateStr, String timeStr) async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('calendar_events');
    Map<String, dynamic> events = data != null ? jsonDecode(data) : {};

    final parts = dateStr.split('.');
    final formattedKey = '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';

    final timeParts = timeStr.split(':');
    final eventDate = DateTime(
      int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]),
      int.parse(timeParts[0]), int.parse(timeParts[1]),
    );

    final calendarEventId = await CalendarService.addEventToCalendar(
      title: title,
      description: '${AppConfig.appName} hatırlatıcısı',
      startDate: eventDate,
      endDate: eventDate.add(const Duration(hours: 1)),
    );

    final Map<String, dynamic> event = {
      'id': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'title': title,
      'time': timeStr,
      if (calendarEventId != null) 'calendarEventId': calendarEventId,
    };

    List<dynamic> existingList = events[formattedKey] ?? [];
    existingList.add(event);
    existingList.sort((a, b) => (a['time'] as String).padLeft(5, '0').compareTo((b['time'] as String).padLeft(5, '0')));
    events[formattedKey] = existingList;

    await prefs.setString('calendar_events', jsonEncode(events));

    if (eventDate.isBefore(DateTime.now())) {
      _addMsg('⚠️ Bu saat geçmiş olduğu için bildirim kurulmadı (not takvime eklendi).');
      return;
    }
    await NotificationService().scheduleNotification(
      id: event['id'] as int, title: '${AppConfig.appName} Hatırlatıcı', body: title, scheduledDate: eventDate,
    );
  }

  Future<void> _deleteAllNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('calendar_events');
    await NotificationService().cancelAllNotifications();
  }

  Future<void> _createBackup() async {
    try {
      await BackupService.createAndShare();
    } catch (e) {
      _addMsg('❌ Yedekleme hatası: $e');
    }
  }

  Future<void> _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final currentTheme = prefs.getBool('dark_mode') ?? false;
    await prefs.setBool('dark_mode', !currentTheme);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(_scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(l10n?.chatTitle ?? "DartexAjanda AI (Sesli)"),
        actions: [
          IconButton(icon: const Icon(Icons.delete_sweep_outlined), onPressed: _clearChatDialog),
        ],
      ),
      body: Column(children: [
        Expanded(child: ListView.builder(
          controller: _scrollController, padding: const EdgeInsets.all(16), itemCount: _messages.length,
          itemBuilder: (context, index) {
            final msg = _messages[index];
            final isUser = msg["role"] == "user";
            return Align(
              alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 6), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                decoration: BoxDecoration(
                  color: isUser ? const Color(0xFF6C63FF) : (isDark ? Colors.grey[850] : Colors.white),
                  borderRadius: BorderRadius.only(topLeft: const Radius.circular(20), topRight: const Radius.circular(20), bottomLeft: Radius.circular(isUser ? 20 : 0), bottomRight: Radius.circular(isUser ? 0 : 20)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))],
                ),
                child: Text(msg["content"]!, style: TextStyle(color: isUser || isDark ? Colors.white : Colors.black87, fontSize: 15)),
              ),
            );
          },
        )),
        if (_isListening) const LinearProgressIndicator(color: Colors.red, backgroundColor: Colors.transparent)
        else if (_isLoading) const LinearProgressIndicator(color: Color(0xFF6C63FF), backgroundColor: Colors.transparent),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
          decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor),
          child: Row(children: [
            Expanded(child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: l10n?.chatHint ?? 'Mesajınızı yazın veya konuşun...',
                filled: true, fillColor: isDark ? Colors.grey[900] : Colors.grey[100],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              onSubmitted: (_) => _sendMessage(),
            )),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                if (_isListening) {
                  _stopListening();
                } else {
                  _startListening();
                }
              },
              child: CircleAvatar(
                backgroundColor: _isListening ? Colors.red : const Color(0xFF6C63FF),
                child: Icon(_isListening ? Icons.mic : Icons.mic_none, color: Colors.white, size: 18),
              ),
            ),
            const SizedBox(width: 4),
            FloatingActionButton.small(backgroundColor: const Color(0xFF6C63FF), onPressed: _sendMessage, child: const Icon(Icons.send, color: Colors.white, size: 18)),
          ]),
        ),
      ]),
    );
  }

  void _clearChatDialog() {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n?.clearChatTitle ?? "Sohbeti Sil"),
        content: Text(l10n?.clearChatMessage ?? "Geçmişi temizlemek istediğine emin misin?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l10n?.cancel ?? "İptal")),
          TextButton(onPressed: () { _clearChat(); Navigator.pop(c); }, child: Text(l10n?.delete ?? "Sil", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}