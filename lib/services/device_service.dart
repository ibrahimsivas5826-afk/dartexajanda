import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android'e özel küçük köprü (MainActivity.kt). Hata durumunda uygulamayı durdurmaz.
class DeviceService {
  static const MethodChannel _ch = MethodChannel('com.simsek.datex/device');

  static Future<T?> _call<T>(String method) async {
    try {
      return await _ch.invokeMethod<T>(method);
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
}
