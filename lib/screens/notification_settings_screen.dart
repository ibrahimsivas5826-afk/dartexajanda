import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/tr.dart';
import '../services/calendar_service.dart';
import '../services/device_service.dart';
import '../services/notification_service.dart';
import '../services/reminder_store.dart';
import '../widgets/reminder_editor.dart' show formatTime;

/// Bildirimler neden gelmiyor? sorusunu tek ekranda cevaplar ve düzeltir.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  final _service = NotificationService();
  NotificationHealth? _health;
  bool _summary = false;
  int _summaryMinutes = 480;
  bool _syncCalendar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Telefon ayarlarından dönünce durumu tazele.
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final health = await _service.health();
    if (!mounted) return;
    setState(() {
      _health = health;
      _summary = prefs.getBool('summary_enabled') ?? false;
      _summaryMinutes = prefs.getInt('summary_minutes') ?? 480;
      _syncCalendar = prefs.getBool(CalendarService.prefKey) ?? false;
    });
  }

  Future<void> _setSummary({bool? enabled, int? minutes}) async {
    final prefs = await SharedPreferences.getInstance();
    if (enabled != null) await prefs.setBool('summary_enabled', enabled);
    if (minutes != null) await prefs.setInt('summary_minutes', minutes);
    if (enabled == true) await _service.ensurePermission();
    await _service.syncAll(ReminderStore.instance.events);
    await _load();
  }

  Future<void> _pickSummaryTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _summaryMinutes ~/ 60, minute: _summaryMinutes % 60),
    );
    if (t != null) await _setSummary(minutes: t.hour * 60 + t.minute);
  }

  Future<void> _setSyncCalendar(bool on) async {
    if (on && !await CalendarService.requestPermission()) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(CalendarService.prefKey, on);
    await _load();
  }

  Future<void> _fixPermission() async {
    if (!await _service.ensurePermission()) await NotificationService.openSettings();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final h = _health;
    return Scaffold(
      appBar: AppBar(title: Text(tr('notif_settings'), style: const TextStyle(fontSize: 18))),
      body: h == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _check(tr('chk_perm'), h.permission ? null : tr('chk_perm_no'), _fixPermission),
                _check(tr('chk_exact'), h.exact ? null : tr('chk_exact_no'), () async {
                  await _service.requestExactAlarm();
                  await _load();
                }),
                _check(
                  tr('chk_batt'),
                  h.restricted
                      ? tr('chk_batt_no')
                      : (h.batteryUnrestricted ? null : tr('chk_batt_opt')),
                  DeviceService.openBatterySettings,
                  serious: h.restricted,
                ),
                if (h.samsung && !h.batteryUnrestricted)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(72, 0, 24, 8),
                    child: Text(tr('samsung_hint'), style: Theme.of(context).textTheme.bodySmall),
                  ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.notifications_active),
                  title: Text(tr('test_now')),
                  onTap: () async {
                    await _service.ensurePermission();
                    await _service.showTest();
                    await _load();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: Text(tr('test_10s')),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await _service.ensurePermission();
                    await _service.scheduleTest();
                    messenger.showSnackBar(SnackBar(content: Text(tr('test_wait'))));
                    await _load();
                  },
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.wb_sunny_outlined),
                  title: Text(tr('summary')),
                  subtitle: Text(tr('summary_hint')),
                  value: _summary,
                  onChanged: (v) => _setSummary(enabled: v),
                ),
                if (_summary)
                  ListTile(
                    leading: const SizedBox(width: 24),
                    title: Text(tr('summary_time')),
                    trailing: Text(
                      formatTime(_summaryMinutes ~/ 60, _summaryMinutes % 60),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    onTap: _pickSummaryTime,
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.edit_calendar),
                  title: Text(tr('sync_cal')),
                  subtitle: Text(tr('sync_cal_hint')),
                  value: _syncCalendar,
                  onChanged: _setSyncCalendar,
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    tr('pending', {'n': h.pending}),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _check(String title, String? problem, Future<void> Function() fix,
      {bool serious = true}) {
    return ListTile(
      leading: Icon(
        problem == null
            ? Icons.check_circle
            : (serious ? Icons.error : Icons.info_outline),
        color: problem == null ? Colors.green : (serious ? Colors.red : Colors.orange),
      ),
      title: Text(title),
      subtitle: Text(problem ?? tr('chk_ok')),
      trailing: problem == null ? null : TextButton(onPressed: fix, child: Text(tr('fix'))),
    );
  }
}
