import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';
import '../logic/reminder_logic.dart';
import '../logic/shopping_logic.dart' show normalizeName;
import '../services/reminder_store.dart';
import '../widgets/reminder_editor.dart';
import '../widgets/reminder_tile.dart';

typedef _Row = (String key, Reminder reminder, DateTime day);

class AllNotesScreen extends StatefulWidget {
  const AllNotesScreen({super.key});

  @override
  State<AllNotesScreen> createState() => _AllNotesScreenState();
}

class _AllNotesScreenState extends State<AllNotesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Geciken / bugün / yaklaşan / tamamlanan olarak ayırır.
  Map<String, List<_Row>> _group(ReminderMap events) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final q = normalizeName(_search.text);
    final overdue = <_Row>[], todays = <_Row>[], upcoming = <_Row>[], done = <_Row>[];

    events.forEach((key, list) {
      for (final r in list) {
        if (q.isNotEmpty && !normalizeName('${r['title']} ${r['note'] ?? ''}').contains(q)) {
          continue;
        }
        if (repeatOf(r) == 'none') {
          final day = parseDayKey(key);
          final row = (key, r, day);
          if (isDoneOn(r, key)) {
            done.add(row);
          } else if (day.isBefore(today)) {
            overdue.add(row);
          } else if (day == today) {
            todays.add(row);
          } else {
            upcoming.add(row);
          }
        } else if (occursOn(r, key, today)) {
          todays.add((key, r, today));
        } else {
          final next = occurrencesAfter(r, key, now);
          if (next.isNotEmpty) {
            final n = next.first;
            upcoming.add((key, r, DateTime(n.year, n.month, n.day)));
          }
        }
      }
    });

    int compare(_Row a, _Row b) {
      final c = a.$3.compareTo(b.$3);
      if (c != 0) return c;
      final (ah, am) = timeOf(a.$2);
      final (bh, bm) = timeOf(b.$2);
      return (ah * 60 + am).compareTo(bh * 60 + bm);
    }

    overdue.sort((a, b) => compare(b, a));
    todays.sort(compare);
    upcoming.sort(compare);
    done.sort((a, b) => compare(b, a));
    return {
      'sec_overdue': overdue,
      'sec_today': todays,
      'sec_upcoming': upcoming,
      'sec_done': done,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final store = ReminderStore.instance;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(l10n.notes), centerTitle: true),
      body: ListenableBuilder(
        listenable: Listenable.merge([store, _search]),
        builder: (context, _) {
          if (store.events.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.event_note, size: 60, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(l10n.noRemindersYet, style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            );
          }
          final sections = _group(store.events);
          final empty = sections.values.every((s) => s.isEmpty);
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            children: [
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: tr('search'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(icon: const Icon(Icons.clear), onPressed: _search.clear),
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              if (empty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(tr('nothing_found'),
                      textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
                ),
              for (final s in sections.entries)
                if (s.value.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                    child: Text(
                      '${tr(s.key)} (${s.value.length})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: s.key == 'sec_overdue'
                            ? Theme.of(context).colorScheme.error
                            : Colors.grey,
                      ),
                    ),
                  ),
                  for (final (key, r, day) in s.value)
                    ReminderTile(
                      key: ValueKey('${s.key}-${r['id']}'),
                      startKey: key,
                      reminder: r,
                      day: day,
                      showDate: s.key != 'sec_today',
                    ),
                ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_notes',
        backgroundColor: const Color(0xFF6C63FF),
        tooltip: l10n.newReminder,
        onPressed: () => showReminderEditor(context, day: DateTime.now()),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
