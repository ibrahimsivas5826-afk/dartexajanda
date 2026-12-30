/// Uygulamanın tek ayar dosyası.
/// Reklam kimlikleri derleme sırasında (GitHub'da "Variables" olarak) verilir;
/// verilmezse reklamlar KAPALI kalır ve kullanıcıya "Test Reklamı" gösterilmez.
class AppConfig {
  static const String appName = 'DartexAjanda';
  static const String appVersion = '1.2.0';

  // Google'ın herkese açık deneme kimlikleri (gerçek reklam DEĞİL).
  static const String _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';

  static const String _bannerRaw =
      String.fromEnvironment('ADMOB_BANNER_ID', defaultValue: '');
  static const String _interstitialRaw =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ID', defaultValue: '');

  static String get admobBannerId =>
      _bannerRaw.isEmpty ? _testBanner : _bannerRaw;
  static String get admobInterstitialId =>
      _interstitialRaw.isEmpty ? _testInterstitial : _interstitialRaw;

  /// Gerçek kimlikler verilmişse true. Aksi halde hiç reklam yüklenmez.
  static bool get adsEnabled =>
      admobBannerId != _testBanner && admobInterstitialId != _testInterstitial;

  static const String feedbackEmail = 'ibrahimsivas5826@gmail.com';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.simsek.datex';
  static const String privacyUrl =
      'https://ibrahimsivas5826-afk.github.io/dartexajanda/';

  /// Harita karoları. Sunucu değişirse derlemede MAP_TILE_URL ile verilebilir.
  static const String mapTileUrl = String.fromEnvironment('MAP_TILE_URL',
      defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');

  /// OpenStreetMap, istek yapan uygulamanın kendini tanıtmasını şart koşar.
  static const String mapUserAgent =
      'DartexAjanda/$appVersion (+$privacyUrl; $feedbackEmail)';
}
