import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';

class AdMobService {
  static InterstitialAd? _interstitialAd;
  static bool _isLoaded = false;
  static bool _isLoading = false;
  static DateTime? _lastShownTime;
  static bool _pendingShow = false;
  static const Duration _cooldown = Duration(minutes: 2);

  /// Reklam gösterilmeyecekse true:
  /// gerçek reklam kimliği verilmemişse ya da kullanıcı "Reklamları Kaldır"ı aldıysa.
  static Future<bool> get isAdsRemoved async {
    if (!AppConfig.adsEnabled) return true;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('ads_removed') ?? false;
  }

  /// Her çağrıda sıfırdan banner oluşturur, sadece yüklendiyse döndürür.
  static Future<BannerAd?> getBannerAd() async {
    if (await isAdsRemoved) return null;

    final completer = Completer<BannerAd?>();

    final BannerAd bannerAd = BannerAd(
      adUnitId: AppConfig.admobBannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          debugPrint('Banner yüklendi');
          if (!completer.isCompleted) {
            completer.complete(ad as BannerAd);
          }
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          debugPrint('Banner yüklenemedi: ${error.message}');
          ad.dispose();
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        },
      ),
    );

    bannerAd.load();
    return completer.future;
  }

  static void loadInterstitialAd() async {
    if (await isAdsRemoved) return;
    if (_isLoading || _isLoaded) return;
    _isLoading = true;

    InterstitialAd.load(
      adUnitId: AppConfig.admobInterstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _interstitialAd = ad;
          _isLoaded = true;
          _isLoading = false;
          debugPrint('Interstitial yüklendi');
          if (_pendingShow && _canShowAd()) _showLoadedAd();
        },
        onAdFailedToLoad: (LoadAdError error) {
          _interstitialAd?.dispose();
          _interstitialAd = null;
          _isLoaded = false;
          _isLoading = false;
          debugPrint('Interstitial yüklenemedi: ${error.message}');
          Future.delayed(const Duration(seconds: 30), () => loadInterstitialAd());
        },
      ),
    );
  }

  static void showInterstitialAd() async {
    if (await isAdsRemoved) return;
    if (!_canShowAd()) return;
    if (_isLoaded && _interstitialAd != null) {
      _showLoadedAd();
    } else {
      _pendingShow = true;
      if (!_isLoading) loadInterstitialAd();
    }
  }

  static void resetAndShowInterstitial() async {
    if (await isAdsRemoved) return;
    _lastShownTime = null;
    showInterstitialAd();
  }

  static void _showLoadedAd() {
    _interstitialAd?.show();
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _isLoaded = false;
    _pendingShow = false;
    _lastShownTime = DateTime.now();
    debugPrint('Interstitial gösterildi.');
    loadInterstitialAd();
  }

  static bool _canShowAd() {
    if (_lastShownTime == null) return true;
    return DateTime.now().difference(_lastShownTime!) >= _cooldown;
  }
}
