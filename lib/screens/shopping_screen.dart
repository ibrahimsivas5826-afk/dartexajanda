import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';
import '../logic/shopping_logic.dart';
import '../services/shopping_store.dart';
import '../widgets/reminder_editor.dart';

/// Alınacaklar: birden fazla liste, hızlı ekleme, işaretleme, paylaşma, hatırlatma.
class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final _store = ShoppingStore.instance;
  final _input = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _store.addText(text);
    _input.clear();
    _focus.requestFocus(); // Art arda ekleme için klavye açık kalır.
  }

  void _snack(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        action: action,
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _remove(ShoppingItem item) {
    final listId = _store.activeId;
    final index = _store.items.indexWhere((i) => i['id'] == item['id']);
    _store.remove(item);
    _snack(
      tr('shop_removed', {'i': item['name']}),
      action: SnackBarAction(
        label: tr('undo'),
        onPressed: () => _store.restore(listId, index, item),
      ),
    );
  }

  Future<void> _share() async {
    if (_store.remaining(_store.active) == 0) return _snack(tr('shop_nothing'));
    try {
      await Share.share(shoppingAsText(_store.active['name'].toString(), _store.items));
    } catch (e) {
      if (mounted) _snack(tr('share_failed', {'e': e}));
    }
  }

  void _remind() {
    final open = _store.items.where((i) => i['done'] != true).toList();
    showReminderEditor(
      context,
      day: DateTime.now(),
      initialTitle: '${tr('shopping')}: ${_store.active['name']}',
      initialNote: open.map((i) {
        final q = (i['qty'] ?? '').toString();
        return q.isEmpty ? i['name'] : '$q ${i['name']}';
      }).join(', '),
    );
  }

  Future<String?> _askName(String title, [String initial = '']) => showDialog<String>(
        context: context,
        builder: (_) => _TextDialog(title: title, fields: [(tr('shop_list_name'), initial)]),
      ).then((v) => v?.split('\n').first.trim());

  Future<void> _newList() async {
    final name = await _askName(tr('shop_new_list'));
    if (name != null && name.isNotEmpty) await _store.addList(name);
  }

  Future<void> _rename() async {
    final name = await _askName(tr('shop_rename'), _store.active['name'].toString());
    if (name != null && name.isNotEmpty) await _store.renameActive(name);
  }

  Future<void> _edit(ShoppingItem item) async {
    final v = await showDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: AppLocalizations.of(context)!.edit,
        fields: [
          (tr('shop_item'), item['name'].toString()),
          (tr('shop_qty'), (item['qty'] ?? '').toString()),
        ],
      ),
    );
    if (v == null) return;
    final parts = v.split('\n');
    if (parts.first.trim().isEmpty) return;
    await _store.edit(item, parts.first.trim(), parts.last.trim());
  }

  Future<void> _deleteList() async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('shop_delete_list')),
        content: Text(tr('shop_delete_msg', {'l': _store.active['name']})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.giveUp)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) await _store.deleteActive();
  }

  void _onMenu(String action) {
    switch (action) {
      case 'remind':
        _remind();
      case 'uncheck':
        _store.uncheckAll();
      case 'rename':
        _rename();
      case 'delete':
        _deleteList();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        if (_store.lists.isEmpty) return const Scaffold();
        final open = _store.items.where((i) => i['done'] != true).toList();
        final bought = _store.items.where((i) => i['done'] == true).toList();
        final suggestions = _store.suggestions();
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(tr('shopping')),
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.share),
                tooltip: tr('shop_share'),
                onPressed: _share,
              ),
              PopupMenuButton<String>(
                onSelected: _onMenu,
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'remind', child: Text(tr('shop_remind'))),
                  if (bought.isNotEmpty)
                    PopupMenuItem(value: 'uncheck', child: Text(tr('shop_uncheck'))),
                  PopupMenuItem(value: 'rename', child: Text(tr('shop_rename'))),
                  if (_store.lists.length > 1)
                    PopupMenuItem(value: 'delete', child: Text(tr('shop_delete_list'))),
                ],
              ),
            ],
          ),
          body: Column(children: [
            _buildLists(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: TextField(
                controller: _input,
                focusNode: _focus,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onEditingComplete: _add,
                decoration: InputDecoration(
                  hintText: tr('shop_add_hint'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  isDense: true,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.add_circle, color: Color(0xFF6C63FF)),
                    onPressed: _add,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                children: [
                  if (suggestions.isNotEmpty) ...[
                    _header(tr('shop_frequent')),
                    Wrap(spacing: 6, children: [
                      for (final s in suggestions)
                        ActionChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: Text(s),
                          onPressed: () => _store.addText(s),
                        ),
                    ]),
                  ],
                  if (_store.items.isEmpty) _emptyView(),
                  if (_store.items.isNotEmpty)
                    _header(open.isEmpty
                        ? tr('shop_all_done')
                        : tr('shop_left', {'n': open.length})),
                  for (final i in open) _buildItem(i),
                  if (bought.isNotEmpty) ...[
                    Row(children: [
                      Expanded(child: _header(tr('shop_bought', {'n': bought.length}))),
                      TextButton(
                        onPressed: _store.clearBought,
                        child: Text(tr('shop_clear_bought')),
                      ),
                    ]),
                    for (final i in bought) _buildItem(i),
                  ],
                ],
              ),
            ),
          ]),
        );
      },
    );
  }

  Widget _buildLists() => SizedBox(
        height: 56,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final l in _store.lists)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(
                  child: ChoiceChip(
                    label: Text(_store.remaining(l) == 0
                        ? l['name'].toString()
                        : '${l['name']} (${_store.remaining(l)})'),
                    selected: l['id'] == _store.activeId,
                    onSelected: (_) => _store.select(l['id'] as int),
                  ),
                ),
              ),
            Center(
              child: ActionChip(
                avatar: const Icon(Icons.add, size: 16),
                label: Text(tr('shop_new_list')),
                onPressed: _newList,
              ),
            ),
          ],
        ),
      );

  Widget _header(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
        child: Text(text,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
      );

  Widget _emptyView() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(children: [
          const Icon(Icons.shopping_cart_outlined, size: 60, color: Colors.grey),
          const SizedBox(height: 12),
          Text(tr('shop_empty'), style: const TextStyle(color: Colors.grey, fontSize: 16)),
          const SizedBox(height: 6),
          Text(tr('shop_empty_hint'),
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
        ]),
      );

  Widget _buildItem(ShoppingItem item) {
    final scheme = Theme.of(context).colorScheme;
    final done = item['done'] == true;
    final qty = (item['qty'] ?? '').toString();
    return Dismissible(
      key: ValueKey(item['id']),
      background: Container(color: scheme.errorContainer),
      onDismissed: (_) => _remove(item),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        // Satırın tamamı işaretler: markette tek elle kullanmak kolay olsun.
        onTap: () => _store.toggle(item),
        leading: Checkbox(value: done, onChanged: (_) => _store.toggle(item)),
        title: Text(
          item['name'].toString(),
          style: TextStyle(
            fontSize: 16,
            decoration: done ? TextDecoration.lineThrough : null,
            color: done ? scheme.onSurfaceVariant : null,
          ),
        ),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (qty.isNotEmpty)
            Text(qty, style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant)),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            tooltip: AppLocalizations.of(context)!.edit,
            onPressed: () => _edit(item),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            tooltip: AppLocalizations.of(context)!.delete,
            onPressed: () => _remove(item),
          ),
        ]),
      ),
    );
  }
}

/// Bir ya da iki alanlı küçük giriş penceresi; değerleri satır satır döndürür.
class _TextDialog extends StatefulWidget {
  final String title;
  final List<(String label, String value)> fields;
  const _TextDialog({required this.title, required this.fields});

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final List<TextEditingController> _controllers = [
    for (final f in widget.fields) TextEditingController(text: f.$2),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controllers.map((c) => c.text).join('\n'));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _controllers.length; i++)
            TextField(
              controller: _controllers[i],
              autofocus: i == 0,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: widget.fields[i].$1),
              onSubmitted: (_) => _submit(),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}
