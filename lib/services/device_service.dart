import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android'e özel küçük köprü (MainActivity.kt). Hata durumunda uygulamayı durdurmaz.
class DeviceService {
  static const MethodChannel _ch = MethodChannel('com.simsek.datex/device');

  static Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args);
    } catch (e) {
      debugPrint('DeviceService.$method: $e');
      return null;
    }
  }

  static Future<String?> timeZone() => _call<String>('timeZone');

  /// Kullanıcı ya da telefon uygulamayı arka planda tamamen kısıtladı mı?
  static Future<bool> backgroundRestricted() async =>
      await _call<bool>('backgroundRestricted') ?? false;

  /// Pil tasarrufundan muaf mı?
  static Future<bool> batteryUnrestricted() async =>
      await _call<bool>('batteryUnrestricted') ?? true;

  static Future<bool> isSamsung() async => await _call<bool>('isSamsung') ?? false;

  static Future<void> openNotificationSettings() => _call<bool>('openNotificationSettings');
  static Future<void> openBatterySettings() => _call<bool>('openBatterySettings');

  // ==================== YERLER (PlaceReminders.kt) ====================

  static Future<String?> placeSync(String config, {bool force = false}) =>
      _call<String>('placeSync', {'config': config, 'force': force});
  static Future<String?> placeEvents() => _call<String>('placeEvents');
  static Future<void> placeCheck() => _call<void>('placeCheck');
  static Future<void> placeCancel(int id) => _call<void>('placeCancel', {'id': id});

  static Future<PlaceStatus> placeStatus() async {
    final m = await _call<Map<Object?, Object?>>('placeStatus') ?? const {};
    return PlaceStatus(
      fine: m['fine'] == true,
      background: m['background'] == true,
      service: m['service'] != false,
    );
  }

  /// Bildirime dokunularak mı açıldı? (bir kez true döner)
  static Future<bool> placeOpened() async => await _call<bool>('placeOpened') ?? false;

  static Future<(double, double)?> currentLocation() async {
    final l = await _call<List<Object?>>('currentLocation')
        .timeout(const Duration(seconds: 20), onTimeout: () => null);
    if (l == null || l.length < 2) return null;
    return ((l[0]! as num).toDouble(), (l[1]! as num).toDouble());
  }

  /// null: arama yapılamadı (internet yok); boş liste: sonuç yok.
  static Future<List<(String, double, double)>?> searchAddress(String q) async {
    final l = await _call<List<Object?>>('searchAddress', {'q': q})
        .timeout(const Duration(seconds: 15), onTimeout: () => null);
    if (l == null) return null;
    return [
      for (final e in l.whereType<Map<Object?, Object?>>())
        ('${e['name']}', (e['lat']! as num).toDouble(), (e['lng']! as num).toDouble()),
    ];
  }

  static Future<void> openLocationSettings() => _call<bool>('openLocationSettings');
  static Future<void> openAppSettings() => _call<bool>('openAppSettings');

  /// Telefon tarafından gelen haberler (alan bildirimi çaldı / bildirime dokunuldu).
  static void listen({required VoidCallback placesChanged, required VoidCallback openPlaces}) {
    _ch.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'placesChanged':
          placesChanged();
        case 'openPlaces':
          openPlaces();
      }
    });
  }
}

class PlaceStatus {
  final bool fine;
  final bool background;
  final bool service;
  const PlaceStatus({required this.fine, required this.background, required this.service});
}
