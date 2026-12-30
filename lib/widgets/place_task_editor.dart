import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';
import '../logic/place_logic.dart';
import '../services/place_store.dart';
import '../services/shopping_store.dart';

/// "Eve girince şunu yap" görevi ekleme / düzenleme. Kaydedilirse true döner.
Future<bool?> showPlaceTaskEditor(
  BuildContext context, {
  PlaceTask? existing,
  int? placeId,
  String? initialTitle,
  String? initialNote,
}) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _PlaceTaskEditor(
        existing: existing,
        placeId: placeId,
        initialTitle: initialTitle,
        initialNote: initialNote,
        messenger: messenger,
      ),
    );
}

class _PlaceTaskEditor extends StatefulWidget {
  final PlaceTask? existing;
  final int? placeId;
  final String? initialTitle;
  final String? initialNote;
  final ScaffoldMessengerState messenger;

  const _PlaceTaskEditor({
    required this.messenger,
    this.existing,
    this.placeId,
    this.initialTitle,
    this.initialNote,
  });

  @override
  State<_PlaceTaskEditor> createState() => _PlaceTaskEditorState();
}

class _PlaceTaskEditorState extends State<_PlaceTaskEditor> {
  final _store = PlaceStore.instance;
  late final TextEditingController _title;
  late final TextEditingController _note;
  late int _place;
  late String _when;
  late bool _once;
  late bool _alarm;
  int? _list;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: (e?['title'] ?? widget.initialTitle ?? '').toString());
    _note = TextEditingController(text: (e?['note'] ?? widget.initialNote ?? '').toString());
    _place = (e?['place'] ?? widget.placeId ?? _store.places.first['id']) as int;
    _when = e == null ? 'enter' : whenOf(e);
    _once = e == null || isOnce(e);
    _alarm = e == null || e['alarm'] == true;
    final list = e?['list'];
    if (ShoppingStore.instance.lists.any((l) => l['id'] == list)) _list = list as int?;
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    var title = _title.text.trim();
    if (title.isEmpty && _list != null) title = tr('shopping');
    if (title.isEmpty || _saving) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    await _store.saveTask({
      ...?widget.existing,
      'place': _place,
      'title': title,
      'note': _note.text.trim(),
      'when': _when,
      'once': _once,
      'alarm': _alarm,
      'list': _list,
    });
    final name = '${_store.place(_place)?['name'] ?? ''}';
    navigator.pop(true);
    widget.messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(tr('pl_saved_$_when', {'p': name})),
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
            Text(tr(widget.existing == null ? 'pl_task_add' : 'pl_task_edit'),
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              autofocus: widget.existing == null && _title.text.isEmpty,
              textCapitalization: TextCapitalization.sentences,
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
            DropdownButtonFormField<int>(
              initialValue: _place,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr('pl_place'),
                prefixIcon: const Icon(Icons.place_outlined),
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final p in _store.places)
                  DropdownMenuItem(value: p['id'] as int, child: Text('${p['name']}')),
              ],
              onChanged: (v) => setState(() => _place = v ?? _place),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                    value: 'enter', icon: const Icon(Icons.login), label: Text(tr('pl_enter'))),
                ButtonSegment(
                    value: 'exit', icon: const Icon(Icons.logout), label: Text(tr('pl_exit'))),
              ],
              showSelectedIcon: false,
              selected: {_when},
              onSelectionChanged: (v) => setState(() => _when = v.first),
            ),
            const SizedBox(height: 10),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                    value: true, icon: const Icon(Icons.looks_one_outlined), label: Text(tr('pl_once'))),
                ButtonSegment(
                    value: false, icon: const Icon(Icons.repeat), label: Text(tr('pl_always'))),
              ],
              showSelectedIcon: false,
              selected: {_once},
              onSelectionChanged: (v) => setState(() => _once = v.first),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _list,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr('pl_list'),
                prefixIcon: const Icon(Icons.shopping_cart_outlined),
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem<int?>(value: null, child: Text(tr('pl_list_none'))),
                for (final l in ShoppingStore.instance.lists)
                  DropdownMenuItem<int?>(value: l['id'] as int, child: Text('${l['name']}')),
              ],
              onChanged: (v) => setState(() => _list = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.alarm),
              title: Text(tr('alarm')),
              subtitle: Text(tr('alarm_hint')),
              value: _alarm,
              onChanged: (v) => setState(() => _alarm = v),
            ),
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
