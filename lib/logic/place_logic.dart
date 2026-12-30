/// Yere göre hatırlatmanın saf mantığı (Flutter'a bağlı değil, test edilebilir).
///
/// Kayıt biçimi:
///   places      = [{id, name, icon, lat, lng, r, on}]
///   place_tasks = [{id, place, title, note, when: enter|exit, once, alarm, list, done, fired}]
library;

import 'dart:math' as math;

typedef Place = Map<String, dynamic>;
typedef PlaceTask = Map<String, dynamic>;

/// Telefon 100 metreden küçük alanlarda güvenilir çalışmaz.
const double minRadius = 100;
const double maxRadius = 1000;
const double defaultRadius = 150;

/// Android uygulama başına en fazla 100 alana izin verir.
const int maxPlaces = 100;

const List<String> placeIcons = ['home', 'work', 'market', 'school', 'health', 'pin'];

double radiusOf(Place p) =>
    ((p['r'] as num?)?.toDouble() ?? defaultRadius).clamp(minRadius, maxRadius);

String whenOf(PlaceTask t) => t['when'] == 'exit' ? 'exit' : 'enter';
bool isOnce(PlaceTask t) => t['once'] != false;

/// Görev şu an bekliyor mu? (tamamlanan ya da bir kez çalıp biten görev beklemez)
bool isWaiting(PlaceTask t) => t['done'] != true && !(isOnce(t) && t['fired'] is int);

/// Alanın tamamı ekrana sığacak yakınlaştırma.
double zoomForRadius(double radius, double latitude, double widthPx) {
  final metersPerPixel = (radius * 2 / 0.6) / widthPx;
  final z = math.log(156543.03392 * math.cos(latitude * math.pi / 180) / metersPerPixel) / math.ln2;
  return z.clamp(3.0, 18.0);
}

String formatRadius(double r) =>
    r >= 1000 ? '${(r / 1000).toStringAsFixed(r % 1000 == 0 ? 0 : 1)} km' : '${r.round()} m';

/// Telefon tarafına verilecek kopya: yalnızca açık alanlar ve bekleyen görevler.
Map<String, dynamic> buildPlaceConfig(
  List<Place> places,
  List<PlaceTask> tasks, {
  required String Function(Place place, PlaceTask task) body,
  required Map<String, String> texts,
  bool Function(PlaceTask task)? skip,
}) {
  final open = {
    for (final p in places)
      if (p['on'] != false) p['id']: p,
  };
  final active = [
    for (final t in tasks)
      if (open.containsKey(t['place']) && isWaiting(t) && !(skip?.call(t) ?? false)) t,
  ];
  final used = {for (final t in active) t['place']};
  return {
    'places': [
      for (final p in open.values.where((p) => used.contains(p['id'])).take(maxPlaces))
        {'id': p['id'], 'lat': p['lat'], 'lng': p['lng'], 'r': radiusOf(p)},
    ],
    'tasks': [
      for (final t in active)
        {
          'id': t['id'],
          'place': t['place'],
          'on': whenOf(t),
          'once': isOnce(t),
          'alarm': t['alarm'] == true,
          'title': (t['title'] ?? '').toString(),
          'body': body(open[t['place']]!, t),
        },
    ],
    'texts': texts,
  };
}
