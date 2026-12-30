import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';
import '../logic/reminder_logic.dart';
import '../screens/places_screen.dart';
import '../services/notification_service.dart';
import '../services/reminder_store.dart';

String formatDay(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

/// "Bugün", "Yarın" ya da tarih.
String friendlyDay(DateTime d) {
  final now = DateTime.now();
  if (dayKey(d) == dayKey(now)) return tr('today');
  if (dayKey(d) == dayKey(addDays(now, 1))) return tr('tomorrow');
  return formatDay(d);
}

String formatTime(int h, int m) =>
    '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

/// Hatırlatıcı ekleme / düzenleme penceresi (Takvim, Notlar ve Alınacaklar kullanır).
Future<void> showReminderEditor(
  BuildContext context, {
  required DateTime day,
  String? startKey,
  Reminder? existing,
  String? initialTitle,
  String? initialNote,
}) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _ReminderEditor(
      day: startKey != null ? parseDayKey(startKey) : day,
      existing: existing,
      initialTitle: initialTitle,
      initialNote: initialNote,
      messenger: messenger,
    ),
  );
}

class _ReminderEditor extends StatefulWidget {
  final DateTime day;
  final Reminder? existing;
  final String? initialTitle;
  final String? initialNote;
  final ScaffoldMessengerState messenger;

  const _ReminderEditor({
    required this.day,
    required this.messenger,
    this.existing,
    this.initialTitle,
    this.initialNote,
  });

  @override
  State<_ReminderEditor> createState() => _ReminderEditorState();
}

class _ReminderEditorState extends State<_ReminderEditor> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  late DateTime _day;
  late TimeOfDay _time;
  late String _repeat;
  late int _before;
  late bool _alarm;
  bool _saving = false;
  static bool _lastAlarm = true;

  Future<void> _loadAlarmChoice() async {
    final prefs = await SharedPreferences.getInstance();
    _lastAlarm = prefs.getBool('alarm_default') ?? true;
    if (mounted && _alarm != _lastAlarm) setState(() => _alarm = _lastAlarm);
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: (e?['title'] ?? widget.initialTitle ?? '').toString());
    _note = TextEditingController(text: (e?['note'] ?? widget.initialNote ?? '').toString());
    _day = widget.day;
    if (e != null) {
      final (h, m) = timeOf(e);
      _time = TimeOfDay(hour: h, minute: m);
    } else {
      // Bugün için sıradaki tam saat, başka gün için 09:00.
      final now = DateTime.now();
      _time = dayKey(_day) == dayKey(now) && now.hour < 23
          ? TimeOfDay(hour: now.hour + 1, minute: 0)
          : const TimeOfDay(hour: 9, minute: 0);
    }
    _repeat = e == null ? 'none' : repeatOf(e);
    _before = e == null ? 0 : beforeOf(e);
    if (!beforeOptions.contains(_before)) _before = 0;
    // Yeni kayıtta son tercih; ilk kullanımda alarm açık.
    _alarm = e == null ? _lastAlarm : e['alarm'] == true;
    if (e == null) _loadAlarmChoice();
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null && mounted) setState(() => _day = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null && mounted) setState(() => _time = t);
  }

  /// Yazılanlar kaybolmadan yere göre hatırlatmaya geçer.
  void _usePlace() {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => PlacesScreen(
        newTaskTitle: _title.text.trim(),
        newTaskNote: _note.text.trim(),
      ),
    ));
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _saving) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final e = widget.existing;
    final reminder = <String, dynamic>{
      ...?e,
      'id': e?['id'] is int ? e!['id'] : DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'title': title,
      'note': _note.text.trim(),
      'time': formatTime(_time.hour, _time.minute),
      'repeat': _repeat,
      'before': _before,
      'alarm': _alarm,
    }
      ..remove('snooze')
      ..remove('done');
    final key = dayKey(_day);
    if (e == null) {
      _lastAlarm = _alarm;
      await (await SharedPreferences.getInstance()).setBool('alarm_default', _alarm);
    }

    String message;
    SnackBarAction? action;
    try {
      final allowed = await NotificationService().ensurePermission();
      await ReminderStore.instance.save(key, reminder);
      final next = occurrencesAfter(reminder, key, DateTime.now());
      if (next.isEmpty) {
        message = tr('past_time');
      } else if (!allowed) {
        message = tr('notif_off_banner');
        action = SnackBarAction(
          label: tr('open_settings'),
          onPressed: NotificationService.openSettings,
        );
      } else {
        message = tr('saved_for', {
          'w': '${friendlyDay(next.first)} ${formatTime(next.first.hour, next.first.minute)}',
        });
      }
    } catch (err) {
      message = tr('error', {'e': err});
    }
    navigator.pop();
    widget.messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        action: action,
        behavior: SnackBarBehavior.floating,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? l10n.newReminder : l10n.editReminder,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              autofocus: widget.existing == null && widget.initialTitle == null,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: tr('reminder_title'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr('reminder_note'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.event),
                  label: Text(friendlyDay(_day)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(formatTime(_time.hour, _time.minute)),
                ),
              ),
            ]),
            if (widget.existing == null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _usePlace,
                  icon: const Icon(Icons.place_outlined),
                  label: Text(tr('pl_use_place')),
                ),
              ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _repeat,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr('repeat'),
                prefixIcon: const Icon(Icons.repeat),
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final r in repeatModes)
                  DropdownMenuItem(value: r, child: Text(tr('repeat_$r'))),
              ],
              onChanged: (v) => setState(() => _repeat = v ?? 'none'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _before,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr('before'),
                prefixIcon: const Icon(Icons.notifications_active_outlined),
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final b in beforeOptions)
                  DropdownMenuItem(value: b, child: Text(tr('before_$b'))),
              ],
              onChanged: (v) => setState(() => _before = v ?? 0),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.alarm),
              title: Text(tr('alarm')),
              subtitle: Text(tr('alarm_hint')),
              value: _alarm,
              onChanged: (v) => setState(() => _alarm = v),
            ),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(l10n.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
