import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';
import '../logic/reminder_logic.dart';
import '../services/notification_service.dart';
import '../services/reminder_store.dart';
import '../widgets/reminder_editor.dart';
import '../widgets/reminder_tile.dart';
import 'places_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> with WidgetsBindingObserver {
  final _store = ReminderStore.instance;
  DateTime _selected = DateTime.now();
  DateTime _focused = DateTime.now();
  bool _notificationsOff = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService().openDay.addListener(_openRequestedDay);
    final requested = NotificationService().openDay.value;
    if (requested != null) {
      _selected = _focused = requested;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => NotificationService().openDay.value = null);
    }
    _checkPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService().openDay.removeListener(_openRequestedDay);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkPermission();
  }

  Future<void> _checkPermission() async {
    final allowed = await NotificationService().isAllowed();
    if (mounted && _notificationsOff == allowed) {
      setState(() => _notificationsOff = !allowed);
    }
  }

  void _openRequestedDay() {
    final d = NotificationService().openDay.value;
    if (d == null || !mounted) return;
    setState(() => _selected = _focused = d);
    NotificationService().openDay.value = null;
  }

  void _moveWeek(int by) => setState(() => _focused = addDays(_focused, 7 * by));

  Future<void> _pickDay() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _selected,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null && mounted) setState(() => _selected = _focused = d);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(l10n.weeklyAgenda,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.place),
            tooltip: tr('pl_title'),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const PlacesScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: tr('today'),
            onPressed: () => setState(() => _selected = _focused = DateTime.now()),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final items = remindersOn(_store.events, _selected);
          return Column(
            children: [
              _buildWeek(l10n),
              const Divider(height: 1),
              if (_notificationsOff && _store.events.isNotEmpty)
                MaterialBanner(
                  leading: const Icon(Icons.notifications_off),
                  content: Text(tr('notif_off_banner')),
                  actions: [
                    TextButton(
                      onPressed: () async {
                        if (!await NotificationService().ensurePermission()) {
                          await NotificationService.openSettings();
                        }
                        await _checkPermission();
                      },
                      child: Text(tr('fix')),
                    ),
                  ],
                ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.event_available, size: 56, color: Colors.grey),
                            const SizedBox(height: 10),
                            Text(l10n.noNoteFound, style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 88),
                        children: [
                          for (final (key, r) in items)
                            ReminderTile(
                              key: ValueKey('${r['id']}'),
                              startKey: key,
                              reminder: r,
                              day: _selected,
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_calendar',
        backgroundColor: const Color(0xFF6C63FF),
        tooltip: l10n.newReminder,
        onPressed: () => showReminderEditor(context, day: _selected),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildWeek(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final first = addDays(_focused, 1 - _focused.weekday);
    final today = dayKey(DateTime.now());
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() > 150) _moveWeek(v < 0 ? 1 : -1);
      },
      child: Container(
        padding: const EdgeInsets.only(bottom: 10),
        color: scheme.surface,
        child: Column(children: [
          Row(children: [
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: _pickDay,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_drop_down),
              label: Text('${l10n.month(_focused.month)} ${_focused.year}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            const Spacer(),
            IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _moveWeek(-1)),
            IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _moveWeek(1)),
          ]),
          Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(child: _buildDay(l10n, scheme, addDays(first, i), today)),
          ]),
        ]),
      ),
    );
  }

  Widget _buildDay(AppLocalizations l10n, ColorScheme scheme, DateTime date, String today) {
    final key = dayKey(date);
    final selected = key == dayKey(_selected);
    final open = remindersOn(_store.events, date).any((r) => !isDoneOn(r.$2, key));
    return InkWell(
      onTap: () => setState(() => _selected = date),
      borderRadius: BorderRadius.circular(12),
      child: Column(children: [
        Text(l10n.weekDay(date.weekday - 1),
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF6C63FF) : null,
            shape: BoxShape.circle,
            border: key == today && !selected
                ? Border.all(color: const Color(0xFF6C63FF), width: 1.5)
                : null,
          ),
          child: Text(
            '${date.day}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : (date.weekday == 7 ? Colors.red : null),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: open ? Colors.orange : Colors.transparent,
            shape: BoxShape.circle,
          ),
        ),
      ]),
    );
  }
}
