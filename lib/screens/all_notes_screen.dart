import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import '../services/notification_service.dart';
import '../services/calendar_service.dart';

class AllNotesScreen extends StatefulWidget {
  const AllNotesScreen({super.key});

  @override
  State<AllNotesScreen> createState() => _AllNotesScreenState();
}

class _AllNotesScreenState extends State<AllNotesScreen> {
  Map<String, List<Map<String, dynamic>>> _allEvents = {};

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
      final Map<String, List<Map<String, dynamic>>> tempEvents = {};
      temp.forEach((key, value) {
        tempEvents[key] = List<Map<String, dynamic>>.from(value);
      });
      setState(() {
        _allEvents = tempEvents;
      });
    }
  }

  void _saveEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> saveData = {};
    _allEvents.forEach((key, value) {
      saveData[key] = value;
    });
    await prefs.setString('calendar_events', jsonEncode(saveData));
  }

  void _deleteNote(String dateKey, int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sil', style: TextStyle(fontSize: 16)),
        content: const Text('Bu hatırlatıcıyı silmek istediğinize emin misiniz?', style: TextStyle(fontSize: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal', style: TextStyle(fontSize: 13))),
          TextButton(
            onPressed: () async {
              final removed = _allEvents[dateKey]![index];
              setState(() {
                _allEvents[dateKey]!.removeAt(index);
                if (_allEvents[dateKey]!.isEmpty) {
                  _allEvents.remove(dateKey);
                }
              });
              _saveEvents();
              // Bildirimi ve sistem takvimi kaydını da kaldır.
              if (removed['id'] is int) {
                await NotificationService().cancelNotification(removed['id'] as int);
              }
              if (removed['calendarEventId'] != null) {
                final calId = await CalendarService.getDefaultCalendarId();
                if (calId != null) {
                  await CalendarService.deleteEvent(calId, removed['calendarEventId'] as String);
                }
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Sil', style: TextStyle(color: Colors.red, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  List<MapEntry<String, List<Map<String, dynamic>>>> _getAllNotesSorted() {
    final entries = _allEvents.entries.toList();
    entries.sort((a, b) => b.key.compareTo(a.key));
    return entries;
  }

  String _formatDate(String dateStr) {
    final parts = dateStr.split('-');
    return '${parts[2]}.${parts[1]}.${parts[0]}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final allNotes = _getAllNotesSorted();
    
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(l10n?.notes ?? 'Notlar', style: const TextStyle(fontSize: 16)),
        centerTitle: true,
      ),
      body: allNotes.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.event_note, size: 60, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(
                    l10n?.noRemindersYet ?? 'Henüz hatırlatıcı eklenmemiş',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n?.addReminderFromCalendar ?? 'Takvim sayfasından hatırlatıcı ekleyin',
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: allNotes.length,
              itemBuilder: (context, index) {
                final entry = allNotes[index];
                final dateStr = entry.key;
                final notes = entry.value;
                final formattedDate = _formatDate(dateStr);
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -2),
                      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                      childrenPadding: const EdgeInsets.only(bottom: 4),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF6C63FF),
                        radius: 14,
                        child: Text(
                          formattedDate.split('.')[0],
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ),
                      title: Text(
                        formattedDate,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      subtitle: Text(
                        '${notes.length} ${l10n?.reminders ?? "hatırlatıcı"}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      children: notes.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final note = entry.value;
                        return ListTile(
                          dense: true,
                          visualDensity: const VisualDensity(vertical: -2),
                          leading: const Icon(Icons.alarm, color: Color(0xFF6C63FF), size: 18),
                          title: Text(note['title'], style: const TextStyle(fontSize: 13)),
                          subtitle: Text(note['time'], style: const TextStyle(fontSize: 11)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                            onPressed: () => _deleteNote(dateStr, idx),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
    );
  }
}