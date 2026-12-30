import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';
import '../logic/reminder_logic.dart';
import '../services/reminder_store.dart';
import 'reminder_editor.dart';

/// Takvim ve Notlar ekranındaki ortak hatırlatıcı satırı.
class ReminderTile extends StatelessWidget {
  final String startKey;
  final Reminder reminder;

  /// Satırın gösterdiği gün (tekrarlayanlarda başlangıç gününden farklıdır).
  final DateTime day;
  final bool showDate;

  const ReminderTile({
    super.key,
    required this.startKey,
    required this.reminder,
    required this.day,
    this.showDate = false,
  });

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteConfirm),
        content: Text(repeatOf(reminder) == 'none'
            ? l10n.deleteConfirmMessage
            : tr('delete_repeat_msg')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.giveUp)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ReminderStore.instance.delete(reminder['id'] as int);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(tr('reminder_deleted')),
        behavior: SnackBarBehavior.floating,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final key = dayKey(day);
    final done = isDoneOn(reminder, key);
    final repeat = repeatOf(reminder);
    final before = beforeOf(reminder);
    final note = (reminder['note'] ?? '').toString().trim();
    final (h, m) = timeOf(reminder);
    final time = formatTime(h, m);
    final late = !done &&
        repeat == 'none' &&
        DateTime(day.year, day.month, day.day, h, m).isBefore(DateTime.now());

    final details = [
      if (repeat != 'none') tr('repeat_$repeat'),
      if (before > 0) tr('before_$before'),
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 4, right: 4),
        onTap: () => showReminderEditor(context,
            day: day, startKey: startKey, existing: reminder),
        leading: Checkbox(
          value: done,
          shape: const CircleBorder(),
          onChanged: (v) =>
              ReminderStore.instance.setDone(reminder['id'] as int, key, v ?? false),
        ),
        title: Text(
          (reminder['title'] ?? '').toString(),
          style: TextStyle(
            fontWeight: FontWeight.w500,
            decoration: done ? TextDecoration.lineThrough : null,
            color: done ? scheme.onSurfaceVariant : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Flexible(
                child: Text(
                  showDate ? '${friendlyDay(day)}  $time' : time,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: late ? scheme.error : scheme.primary,
                  ),
                ),
              ),
              if (reminder['alarm'] == true) ...[
                const SizedBox(width: 6),
                Icon(Icons.alarm, size: 15, color: scheme.primary),
              ],
            ]),
            if (details.isNotEmpty) Text(details),
            if (note.isNotEmpty) Text(note, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: AppLocalizations.of(context)!.delete,
          onPressed: () => _delete(context),
        ),
      ),
    );
  }
}
