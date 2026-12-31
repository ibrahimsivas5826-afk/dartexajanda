import 'package:flutter/material.dart';
import 'package:upgrader/upgrader.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';
import 'calendar_screen.dart';
import 'all_notes_screen.dart';
import 'vault_screen.dart';
import 'gallery_screen.dart';
import 'places_screen.dart';
import 'shopping_screen.dart';
import 'settings_screen.dart';
import '../services/admob_service.dart';
import '../services/device_service.dart';
import '../services/notification_service.dart';
import '../services/place_store.dart';
import '../services/reminder_store.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/app_config.dart';

class HomeScreen extends StatefulWidget {
  final Function(bool) onThemeChanged;
  final bool isDarkMode;

  const HomeScreen({
    super.key,
    required this.onThemeChanged,
    required this.isDarkMode,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  BannerAd? _bannerAd;
  bool _isBannerLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService().openDay.addListener(_showCalendar);
    DeviceService.listen(
      placesChanged: PlaceStore.instance.refresh,
      openPlaces: _openPlacesIfAsked,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPlacesIfAsked());
    if (AppConfig.adsEnabled) {
      _showAdWithDelay();
      _loadBanner();
    } else {
      _isBannerLoading = false;
    }
  }

  /// Bildirime dokununca takvim sekmesi açılır.
  void _showCalendar() {
    if (NotificationService().openDay.value == null || !mounted || _currentIndex == 0) return;
    setState(() => _currentIndex = 0);
  }

  /// Alan bildirimine dokununca yerler ekranı açılır.
  Future<void> _openPlacesIfAsked() async {
    if (!await DeviceService.placeOpened() || !mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const PlacesScreen()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Uygulama arkadayken bildirimden yapılan değişiklikleri göster.
    if (state == AppLifecycleState.resumed) {
      ReminderStore.instance.load();
      PlaceStore.instance.refresh();
      DeviceService.placeCheck();
    }
  }

  Future<void> _showAdWithDelay() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    AdMobService.resetAndShowInterstitial();
  }

  Future<void> _loadBanner() async {
    try {
      final banner = await AdMobService.getBannerAd();
      if (!mounted) return;
      setState(() {
        _bannerAd = banner;
        _isBannerLoading = false;
      });
    } catch (e) {
      debugPrint('Banner yükleme hatası: $e');
      if (mounted) setState(() => _isBannerLoading = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService().openDay.removeListener(_showCalendar);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final List<Widget> screens = [
      const CalendarScreen(),
      const AllNotesScreen(),
      const ShoppingScreen(),
      const VaultScreen(),
      const GalleryScreen(),
      SettingsScreen(
        onThemeChanged: widget.onThemeChanged,
        isDarkMode: widget.isDarkMode,
      ),
    ];

    return Scaffold(
        body: UpgradeAlert(
          child: Column(
            children: [
              Expanded(child: screens[_currentIndex]),
              if (_bannerAd != null && !_isBannerLoading)
                SizedBox(
                  height: _bannerAd!.size.height.toDouble(),
                  width: _bannerAd!.size.width.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
            ],
          ),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: widget.isDarkMode ? const Color(0xFF1E1E2E) : Colors.white,
          selectedItemColor: const Color(0xFF6C63FF),
          unselectedItemColor: widget.isDarkMode ? Colors.grey[400] : Colors.grey[600],
          // 6 sekme dar ekrana sığsın.
          selectedFontSize: 11,
          unselectedFontSize: 10,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          items: [
            BottomNavigationBarItem(icon: const Icon(Icons.calendar_today), label: l10n?.calendar ?? "Takvim"),
            BottomNavigationBarItem(icon: const Icon(Icons.list_alt), label: l10n?.notes ?? "Notlar"),
            BottomNavigationBarItem(icon: const Icon(Icons.shopping_cart), label: tr('shopping')),
            BottomNavigationBarItem(icon: const Icon(Icons.lock), label: l10n?.vault ?? "Kasa"),
            BottomNavigationBarItem(icon: const Icon(Icons.photo_library), label: l10n?.gallery ?? "Galeri"),
            BottomNavigationBarItem(icon: const Icon(Icons.settings), label: l10n?.settings ?? "Ayarlar"),
          ],
        ),
    );
  }
}
