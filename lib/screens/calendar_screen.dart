import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../services/calendar_service.dart';
import '../l10n/app_localizations.dart';
import '../config/app_config.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  Map<String, List<Map<String, dynamic>>> _events = {};

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  void _loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('calendar_events');
    if (data != null) {
      final Map<String, dynamic> temp = jsonDecode(data);
      setState(() {
        _events = temp.map((key, value) =>
            MapEntry(key, List<Map<String, dynamic>>.from(value)));
      });
    }
  }

  void _saveEvents() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('calendar_events', jsonEncode(_events));
  }

  String _dayKey(DateTime day) {
    return '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
  }

  List<DateTime> _generateWeekDays(DateTime focusedDay) {
    int currentDay = focusedDay.weekday;
    DateTime firstDayOfWeek = focusedDay.subtract(Duration(days: currentDay - 1));
    return List.generate(7, (index) => firstDayOfWeek.add(Duration(days: index)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weekDays = _generateWeekDays(_focusedDay);
    final String selectedKey = _dayKey(_selectedDay);
    final List<Map<String, dynamic>> dayEvents = _events[selectedKey] ?? [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(l10n?.weeklyAgenda ?? 'Haftalık Ajanda', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: Theme.of(context).colorScheme.surface,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "${l10n?.month(_focusedDay.month) ?? _getMonthName(_focusedDay.month)} ${_focusedDay.year}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Row(
                        children: [
                          IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _focusedDay = _focusedDay.subtract(const Duration(days: 7)))),
                          IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => _focusedDay = _focusedDay.add(const Duration(days: 7)))),
                        ],
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: weekDays.map((date) {
                    bool isSelected = _dayKey(date) == _dayKey(_selectedDay);
                    bool hasEvent = _events.containsKey(_dayKey(date));
                    
                    return GestureDetector(
                      onTap: () => setState(() => _selectedDay = date),
                      child: Column(
                        children: [
                          Text(
                            l10n?.weekDay(date.weekday - 1) ?? _getShortDayName(date.weekday),
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF6C63FF) : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              "${date.day}",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : (date.weekday == 7 ? Colors.red : null),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 5, height: 5,
                            decoration: BoxDecoration(
                              color: hasEvent ? Colors.orange : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: dayEvents.isEmpty
                ? Center(child: Text(l10n?.noNoteFound ?? 'Not bulunamadı.', style: const TextStyle(color: Colors.grey)))
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: dayEvents.length,
                    itemBuilder: (context, index) {
                      final event = dayEvents[index];
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.withOpacity(0.2)),
                        ),
                        child: ListTile(
                          title: Text(event['title'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                          subtitle: Text(event['time'], style: const TextStyle(fontSize: 12, color: Color(0xFF6C63FF), fontWeight: FontWeight.bold)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(icon: const Icon(Icons.edit_note, color: Colors.blue), onPressed: () => _showEventDialog(existingEvent: event, index: index)),
                              IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => _confirmDelete(selectedKey, index, event)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: "fab_calendar",
        backgroundColor: const Color(0xFF6C63FF),
        onPressed: () => _showEventDialog(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
    return months[month - 1];
  }

  String _getShortDayName(int weekday) {
    const days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    return days[weekday - 1];
  }

  void _showEventDialog({Map<String, dynamic>? existingEvent, int? index}) {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController(text: existingEvent?['title'] ?? '');
    TimeOfDay selectedTime = existingEvent != null 
        ? TimeOfDay(hour: int.parse(existingEvent['time'].split(':')[0]), minute: int.parse(existingEvent['time'].split(':')[1]))
        : TimeOfDay.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text(existingEvent == null ? (l10n?.newReminder ?? 'Yeni Hatırlatıcı') : (l10n?.editReminder ?? 'Düzenle')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: titleController, autofocus: true, decoration: InputDecoration(hintText: l10n?.yourNote ?? 'Notunuz...')),
            const SizedBox(height: 10),
            ListTile(
              title: Text(l10n?.selectTime ?? 'Saat Seç'),
              subtitle: Text(selectedTime.format(context), style: const TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.bold)),
              onTap: () async {
                final time = await showTimePicker(context: context, initialTime: selectedTime);
                if (time != null) setStateDialog(() => selectedTime = time);
              },
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n?.cancel ?? 'İptal')),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.trim().isEmpty) return;
                final String key = _dayKey(_selectedDay);
                final int id = existingEvent?['id'] ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
                
                final eventDate = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day, selectedTime.hour, selectedTime.minute);
                final messenger = ScaffoldMessenger.of(this.context);
                final navigator = Navigator.of(context);

                // Düzenlemede eski sistem takvimi kaydını sil (çift kayıt oluşmasın).
                if (existingEvent?['calendarEventId'] != null) {
                  final oldCalId = await CalendarService.getDefaultCalendarId();
                  if (oldCalId != null) {
                    await CalendarService.deleteEvent(oldCalId, existingEvent!['calendarEventId'] as String);
                  }
                }

                final calendarEventId = await CalendarService.addEventToCalendar(
                  title: titleController.text.trim(),
                  description: '${AppConfig.appName} hatırlatıcısı',
                  startDate: eventDate,
                  endDate: eventDate.add(const Duration(hours: 1)),
                );

                final newEvent = {
                  'id': id,
                  'title': titleController.text.trim(),
                  'time': '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                  if (calendarEventId != null) 'calendarEventId': calendarEventId,
                };

                setState(() {
                  if (index != null) {
                    _events[key]![index] = newEvent;
                  } else {
                    _events[key] = [...(_events[key] ?? []), newEvent];
                  }
                  _events[key]!.sort((a, b) => (a['time'] as String).padLeft(5, '0').compareTo((b['time'] as String).padLeft(5, '0')));
                });
                _saveEvents();

                if (eventDate.isBefore(DateTime.now())) {
                  messenger.showSnackBar(const SnackBar(content: Text('Seçilen saat geçmiş olduğu için bildirim kurulmadı.')));
                } else {
                  await NotificationService().scheduleNotification(
                    id: id,
                    title: '${AppConfig.appName} Hatırlatıcı',
                    body: newEvent['title'] as String,
                    scheduledDate: eventDate,
                  );
                }
                navigator.pop();
              },
              child: Text(l10n?.save ?? 'Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(String key, int index, Map<String, dynamic> event) {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.deleteConfirm ?? 'Silme Onayı'),
        content: Text(l10n?.deleteConfirmMessage ?? 'Bu notu silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n?.giveUp ?? 'Vazgeç')),
          TextButton(
            onPressed: () async {
              if (event['calendarEventId'] != null) {
                final calendarId = await CalendarService.getDefaultCalendarId();
                if (calendarId != null) {
                  await CalendarService.deleteEvent(calendarId, event['calendarEventId'] as String);
                }
              }
              setState(() {
                _events[key]!.removeAt(index);
                if (_events[key]!.isEmpty) _events.remove(key);
              });
              _saveEvents();
              await NotificationService().cancelNotification(event['id'] as int);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(l10n?.delete ?? 'Sil', style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}