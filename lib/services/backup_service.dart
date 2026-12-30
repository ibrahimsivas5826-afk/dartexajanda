import 'dart:convert';
import 'dart:io' show File;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Yedek oluşturma. Depolama izni GEREKTİRMEZ: dosya geçici klasörde yazılır ve
/// paylaşma ekranı açılır; kullanıcı nereye kaydedeceğini (Drive, Dosyalar, e-posta...) seçer.
class BackupService {
  /// Yedekte olmaması gerekenler (cihaza/satın alıma özel ayarlar).
  static const Set<String> skipKeys = {
    'ads_removed', 'biometric_enabled', 'device_time_zone', 'sync_system_calendar', 'chat_history',
  };

  static Future<void> createAndShare() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> allData = {};
    for (final key in prefs.getKeys()) {
      if (skipKeys.contains(key)) continue;
      allData[key] = prefs.get(key);
    }

    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/dartexajanda_yedek_$stamp.json');
    await file.writeAsString(jsonEncode(allData));

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: 'DartexAjanda yedeği',
    );
  }
}
