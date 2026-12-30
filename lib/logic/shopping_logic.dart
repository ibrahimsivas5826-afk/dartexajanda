/// Alınacaklar listesinin saf mantığı (test edilebilir).
library;

/// "2 kg domates, süt; 3 ekmek" gibi bir metni ürünlere ayırır.
/// Ondalık virgül (1,5 kg) ürün ayırıcı sayılmaz.
List<(String name, String qty)> parseShoppingInput(String text) {
  final parts = text.split(RegExp(r'[\n;]|,(?!\d)|(?<!\d),'));
  final out = <(String, String)>[];
  for (var raw in parts) {
    raw = raw.replaceFirst(RegExp(r'^\s*[-•*✓☐✔]+\s*'), '').trim();
    if (raw.isEmpty) continue;
    out.add(splitQuantity(raw));
  }
  return out;
}

final RegExp _qty = RegExp(
  r'^(\d+(?:[.,]\d+)?)\s*(kg|kilo|gr|g|lt|litre|l|ml|adet|paket|kutu|şişe|sise|koli|demet|pcs|pack|packs|bottle|bottles|stück|stk|packung|flasche|кг|г|л|мл|шт|уп)?\.?\s+(.+)$',
  caseSensitive: false,
);

(String, String) splitQuantity(String raw) {
  final m = _qty.firstMatch(raw);
  if (m == null) return (raw, '');
  final unit = m.group(2);
  return (m.group(3)!.trim(), unit == null ? m.group(1)! : '${m.group(1)} $unit');
}

String normalizeName(String s) =>
    s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase().trim();

/// Paylaşılacak düz metin.
String shoppingAsText(String listName, List<Map<String, dynamic>> items) {
  final b = StringBuffer('$listName\n');
  for (final i in items.where((i) => i['done'] != true)) {
    final q = (i['qty'] ?? '').toString();
    b.writeln('- ${q.isEmpty ? '' : '$q '}${i['name']}');
  }
  return b.toString().trimRight();
}
