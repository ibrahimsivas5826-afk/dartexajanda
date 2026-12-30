import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';
import '../logic/place_logic.dart';
import '../services/device_service.dart';
import '../services/notification_service.dart';
import '../services/place_store.dart';
import '../widgets/place_task_editor.dart';
import 'place_edit_screen.dart';

IconData placeIcon(Object? name) => switch (name) {
      'home' => Icons.home,
      'work' => Icons.work,
      'market' => Icons.shopping_cart,
      'school' => Icons.school,
      'health' => Icons.local_hospital,
      _ => Icons.place,
    };

/// Konum izni istenmeden önce ne için kullanılacağını anlatır (Google Play şartı).
/// İzin varsa ya da verilirse true döner.
Future<bool> askLocation(BuildContext context) async {
  if ((await DeviceService.placeStatus()).fine) return true;
  if (!context.mounted) return false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.location_on, size: 36),
      title: Text(tr('pl_disc_title')),
      content: SingleChildScrollView(child: Text(tr('pl_disc'))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('pl_not_now'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('pl_continue'))),
      ],
    ),
  );
  if (ok != true) return false;
  final result = await Permission.locationWhenInUse.request();
  if (result.isPermanentlyDenied) await DeviceService.openAppSettings();
  return (await DeviceService.placeStatus()).fine;
}

/// Uygulama kapalıyken de çalışması için "Her zaman izin ver".
Future<bool> askAlways(BuildContext context) async {
  if (!await askLocation(context)) return false;
  if ((await DeviceService.placeStatus()).background) return true;
  if (!context.mounted) return false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.my_location, size: 36),
      title: Text(tr('pl_always_title')),
      content: SingleChildScrollView(child: Text(tr('pl_always_msg'))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('pl_not_now'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('pl_continue'))),
      ],
    ),
  );
  if (ok != true) return false;
  final result = await Permission.locationAlways.request();
  if (result.isPermanentlyDenied) await DeviceService.openAppSettings();
  final granted = (await DeviceService.placeStatus()).background;
  if (granted) await PlaceStore.instance.sync(force: true);
  return granted;
}

/// Alanlar ve her alanda yapılacaklar.
class PlacesScreen extends StatefulWidget {
  /// Hatırlatıcı penceresinden gelindiyse yazılmış başlık ve açıklama.
  final String? newTaskTitle;
  final String? newTaskNote;

  const PlacesScreen({super.key, this.newTaskTitle, this.newTaskNote});

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> with WidgetsBindingObserver {
  final _store = PlaceStore.instance;
  PlaceStatus? _status;
  bool _notificationsOff = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
    if (widget.newTaskTitle != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _store.places.isEmpty ? _addPlace() : _editTask(null);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check(resync: true);
  }

  Future<void> _check({bool resync = false}) async {
    final before = _status;
    final s = await DeviceService.placeStatus();
    final allowed = await NotificationService().isAllowed();
    // İzin ya da konum yeni açıldıysa alanlar hemen kurulur.
    if (resync && s.background && s.service && (before?.background != true || before?.service != true || _store.result != 'ok')) {
      await _store.sync(force: true);
    }
    if (mounted) {
      setState(() {
        _status = s;
        _notificationsOff = !allowed;
      });
    }
  }

  Future<void> _addPlace() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_store.places.length >= maxPlaces) {
      messenger.showSnackBar(SnackBar(content: Text(tr('pl_max'))));
      return;
    }
    // İzin verilmese de haritadan seçim yapılabilir.
    await askLocation(context);
    if (!mounted) return;
    final id = await Navigator.of(context)
        .push(MaterialPageRoute<int>(builder: (_) => const PlaceEditScreen()));
    await _check();
    if (id != null && mounted) await _editTask(null, placeId: id);
  }

  Future<void> _editPlace(Place p) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<int>(builder: (_) => PlaceEditScreen(existing: p)));
    await _check();
  }

  Future<void> _editTask(PlaceTask? task, {int? placeId}) async {
    final saved = await showPlaceTaskEditor(
      context,
      existing: task,
      placeId: placeId,
      initialTitle: task == null ? widget.newTaskTitle : null,
      initialNote: task == null ? widget.newTaskNote : null,
    );
    if (saved != true || !mounted) return;
    await NotificationService().ensurePermission();
    if (mounted) await askAlways(context);
    await _check();
  }

  void _undoBar(String text, Future<void> Function() undo) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(label: tr('undo'), onPressed: undo),
      ));
  }

  Future<void> _deleteTask(PlaceTask t) async {
    final undo = await _store.deleteTask(t['id'] as int);
    if (mounted) _undoBar(tr('pl_task_deleted'), undo);
  }

  (String, Future<void> Function())? _problem() {
    final s = _status;
    if (s == null || _store.places.isEmpty) return null;
    if (_notificationsOff) {
      return (
        tr('notif_off_banner'),
        () async {
          if (!await NotificationService().ensurePermission()) {
            await NotificationService.openSettings();
          }
        }
      );
    }
    if (!s.fine) return (tr('pl_warn_fine'), () async => askLocation(context));
    if (!s.background) return (tr('pl_warn_bg'), () async => askAlways(context));
    if (!s.service) return (tr('pl_warn_off'), DeviceService.openLocationSettings);
    if (_store.result != 'ok') {
      return (tr('pl_warn_fail'), () async => _store.sync(force: true));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('pl_title'), style: const TextStyle(fontSize: 18))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_places',
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        onPressed: _addPlace,
        icon: const Icon(Icons.add_location_alt),
        label: Text(tr('pl_add')),
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final problem = _problem();
          return Column(children: [
            if (problem != null)
              MaterialBanner(
                leading: const Icon(Icons.warning_amber, color: Colors.orange),
                content: Text(problem.$1),
                actions: [
                  TextButton(
                    onPressed: () async {
                      await problem.$2();
                      await _check();
                    },
                    child: Text(tr('fix')),
                  ),
                ],
              ),
            Expanded(
              child: _store.places.isEmpty
                  ? _empty(context)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 96),
                      children: [
                        for (final p in _store.places) _card(context, p),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(tr('pl_delay_note'),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall),
                        ),
                      ],
                    ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _empty(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 16, 32, 96),
          child: Column(children: [
            const Icon(Icons.share_location, size: 72, color: Colors.grey),
            const SizedBox(height: 12),
            Text(tr('pl_empty'), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(tr('pl_empty_hint'), textAlign: TextAlign.center),
          ]),
        ),
      );

  Widget _card(BuildContext context, Place p) {
    final scheme = Theme.of(context).colorScheme;
    final on = p['on'] != false;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Column(children: [
        ListTile(
          onTap: () => _editPlace(p),
          leading: CircleAvatar(
            backgroundColor: on ? const Color(0xFF6C63FF) : scheme.surfaceContainerHighest,
            foregroundColor: on ? Colors.white : scheme.onSurfaceVariant,
            child: Icon(placeIcon(p['icon'])),
          ),
          title: Text('${p['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(formatRadius(radiusOf(p))),
          trailing: Switch(value: on, onChanged: (v) => _store.setOn(p['id'] as int, v)),
        ),
        for (final t in _store.tasksOf(p['id'])) _task(context, t),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 4),
            child: TextButton.icon(
              onPressed: () => _editTask(null, placeId: p['id'] as int),
              icon: const Icon(Icons.add),
              label: Text(tr('pl_task_add')),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _task(BuildContext context, PlaceTask t) {
    final scheme = Theme.of(context).colorScheme;
    final waiting = isWaiting(t);
    final note = (t['note'] ?? '').toString().trim();
    final fired = !waiting && t['done'] != true;
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 6, right: 4),
      onTap: () => _editTask(t),
      leading: Checkbox(
        value: t['done'] == true,
        shape: const CircleBorder(),
        onChanged: (v) => _store.setDone(t['id'] as int, v ?? false),
      ),
      title: Text(
        '${t['title']}',
        style: TextStyle(
          fontSize: 15,
          decoration: t['done'] == true ? TextDecoration.lineThrough : null,
          color: waiting ? null : scheme.onSurfaceVariant,
        ),
      ),
      subtitle: Text(
        [
          if (fired)
            tr('pl_fired')
          else
            '${tr(whenOf(t) == 'enter' ? 'pl_enter' : 'pl_exit')} · ${tr(isOnce(t) ? 'pl_once' : 'pl_always')}',
          if (note.isNotEmpty) note,
        ].join('\n'),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: waiting ? scheme.primary : scheme.onSurfaceVariant),
      ),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (fired)
          IconButton(
            icon: const Icon(Icons.replay),
            tooltip: tr('pl_rearm'),
            onPressed: () => _store.setDone(t['id'] as int, false),
          ),
        IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: AppLocalizations.of(context)!.delete,
          onPressed: () => _deleteTask(t),
        ),
      ]),
    );
  }
}
