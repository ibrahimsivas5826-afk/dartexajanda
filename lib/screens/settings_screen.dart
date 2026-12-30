import 'dart:async';
import 'dart:io' show File;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../l10n/app_localizations.dart';
import '../main.dart';
import '../config/app_config.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../services/place_store.dart';
import '../services/reminder_store.dart';
import '../services/shopping_store.dart';
import '../l10n/tr.dart';
import 'notification_settings_screen.dart';
import 'places_screen.dart';

class SettingsScreen extends StatefulWidget {
  final Function(bool) onThemeChanged;
  final bool isDarkMode;

  const SettingsScreen({super.key, required this.onThemeChanged, required this.isDarkMode});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _darkMode;
  bool _biometricEnabled = false;
  bool _isLoading = false;
  bool _adsRemoved = false;
  bool _isPurchasing = false;
  String _selectedLanguage = 'tr';
  final _storage = const FlutterSecureStorage();
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;

  final Map<String, String> _languages = {
    'tr': '🇹🇷 Türkçe',
    'en': '🇬🇧 English',
    'de': '🇩🇪 Deutsch',
    'ru': '🇷🇺 Русский',
  };

  @override
  void initState() {
    super.initState();
    _darkMode = widget.isDarkMode;
    _loadSettings();
    _initializeIAP();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _biometricEnabled = prefs.getBool('biometric_enabled') ?? false;
      _selectedLanguage = prefs.getString('app_language') ?? 'tr';
      _adsRemoved = prefs.getBool('ads_removed') ?? false;
    });
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    super.dispose();
  }

  Future<void> _initializeIAP() async {
    if (!AppConfig.adsEnabled) return; // Reklam yoksa satın alma da gösterilmez.
    _purchaseSub = _inAppPurchase.purchaseStream.listen(
      (List<PurchaseDetails> purchaseDetailsList) {
        _handlePurchaseUpdates(purchaseDetailsList);
      },
      onError: (Object e) => debugPrint('Satın alma akışı hatası: $e'),
    );
    // Daha önce satın alındıysa (yeniden kurulum / yeni telefon) otomatik geri yükle.
    if (kReleaseMode && !_adsRemoved) {
      try {
        if (await _inAppPurchase.isAvailable()) {
          await _inAppPurchase.restorePurchases();
        }
      } catch (e) {
        debugPrint('Satın alma geri yükleme hatası: $e');
      }
    }
  }

  void _handlePurchaseUpdates(List<PurchaseDetails> purchaseDetailsList) {
    for (var purchaseDetails in purchaseDetailsList) {
      if ((purchaseDetails.status == PurchaseStatus.purchased ||
              purchaseDetails.status == PurchaseStatus.restored) &&
          purchaseDetails.productID == 'remove_ads') {
        _completePurchase(purchaseDetails);
      } else if (purchaseDetails.status == PurchaseStatus.error ||
          purchaseDetails.status == PurchaseStatus.canceled) {
        if (mounted) setState(() => _isPurchasing = false);
        if (purchaseDetails.pendingCompletePurchase) {
          _inAppPurchase.completePurchase(purchaseDetails);
        }
      } else if (purchaseDetails.pendingCompletePurchase) {
        _inAppPurchase.completePurchase(purchaseDetails);
      }
    }
  }

  Future<void> _completePurchase(PurchaseDetails purchaseDetails) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ads_removed', true);
    if (purchaseDetails.pendingCompletePurchase) {
      await _inAppPurchase.completePurchase(purchaseDetails);
    }
    if (!mounted) return;
    setState(() {
      _adsRemoved = true;
      _isPurchasing = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ads_done'))),
      );
    }
  }

  Future<void> _buyRemoveAds() async {
    // Debug'da veya Play Store dışı kurulumda IAP çalışmaz, uyarı verelim
    if (!kReleaseMode) {
      _showSnackBar(
        tr('iap_only_play'),
        isError: false,
      );
      return;
    }

    setState(() => _isPurchasing = true);

    try {
      final bool available = await _inAppPurchase.isAvailable();
      if (!available) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('store_na'))),
          );
        }
        setState(() => _isPurchasing = false);
        return;
      }

      const Set<String> productIds = {'remove_ads'};
      final ProductDetailsResponse response = 
          await _inAppPurchase.queryProductDetails(productIds);

      if (response.productDetails.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('product_na'))),
          );
        }
        setState(() => _isPurchasing = false);
        return;
      }

      final ProductDetails product = response.productDetails.first;
      final PurchaseParam purchaseParam = PurchaseParam(productDetails: product);
      await _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      debugPrint('Satın alma hatası: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('error', {'e': e}))),
        );
      }
      setState(() => _isPurchasing = false);
    }
  }

  Future<void> _changeLanguage(String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', langCode);
    setState(() => _selectedLanguage = langCode);
    appLang = langCode;
    // Kanal adları ve kurulu bildirimler de yeni dile geçsin.
    await NotificationService().createChannels();
    unawaited(NotificationService().syncAll(ReminderStore.instance.events));
    if (mounted) DatexApp.restartApp(context);
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.languageDialogTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _languages.entries.map((entry) {
            return RadioListTile<String>(
              title: Text(entry.value),
              value: entry.key,
              groupValue: _selectedLanguage,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null && value != _selectedLanguage) {
                  _changeLanguage(value);
                }
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('close_btn')),
          ),
        ],
      ),
    );
  }

  // Yedekte olmaması gerekenler (cihaza/satın alıma özel ayarlar).
  static const Set<String> _skipKeys = BackupService.skipKeys;

  /// Yedeği bir .json dosyası olarak oluşturur ve paylaşma ekranını açar
  /// (Drive'a kaydet, e-posta, WhatsApp, Dosyalar... kullanıcı seçer).
  /// Depolama izni gerekmez.
  Future<void> _backupToDevice() async {
    setState(() => _isLoading = true);
    try {
      await BackupService.createAndShare();
      _showSnackBar(tr('backup_ready'));
    } catch (e) {
      _showSnackBar(tr('backup_err', {'e': e}), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Kullanıcının seçtiği yedek (.json) dosyasından geri yükler.
  Future<void> _restoreFromDevice() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: false,
      );
      if (result == null || result.files.isEmpty) return;
      final path = result.files.first.path;
      if (path == null) return;

      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('restore')),
          content: Text(tr('restore_msg')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(AppLocalizations.of(context)!.giveUp)),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('restore'))),
          ],
        ),
      );
      if (ok != true) return;

      setState(() => _isLoading = true);

      final jsonString = await File(path).readAsString();
      final decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) {
        throw FormatException(tr('restore_bad'));
      }
      if (!decoded.containsKey('calendar_events') && !decoded.containsKey('shopping_lists')) {
        throw FormatException(tr('restore_bad'));
      }

      final prefs = await SharedPreferences.getInstance();
      for (var entry in decoded.entries) {
        final key = entry.key;
        final value = entry.value;
        if (_skipKeys.contains(key)) continue;

        if (value is String) {
          await prefs.setString(key, value);
        } else if (value is bool) {
          await prefs.setBool(key, value);
        } else if (value is int) {
          await prefs.setInt(key, value);
        } else if (value is double) {
          await prefs.setDouble(key, value);
        } else if (value is List) {
          await prefs.setStringList(key, value.map((e) => e.toString()).toList());
        } else if (value is Map) {
          await prefs.setString(key, jsonEncode(value));
        }
      }

      // Geri yüklenen hatırlatıcıların bildirimleri de kurulsun.
      await NotificationService().ensurePermission();
      await ReminderStore.instance.forgetCalendarLinks();
      await ShoppingStore.instance.load();
      await PlaceStore.instance.load();
      await PlaceStore.instance.sync(force: true);
      _showSnackBar(tr('restore_ok'));
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) DatexApp.restartApp(context);
      });
    } catch (e) {
      _showSnackBar(tr('restore_err', {'e': e}), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendFeedback() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: AppConfig.feedbackEmail,
      query: 'subject=${Uri.encodeComponent(tr('fb_subject'))}&body=${Uri.encodeComponent(tr('fb_body'))}',
    );
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      _showSnackBar(tr('mail_na'), isError: true);
    }
  }

  Future<void> _shareApp() async {
    try {
      await Share.share(tr('share_app_text', {'u': AppConfig.playStoreUrl}));
    } catch (e) {
      _showSnackBar(tr('share_failed', {'e': e}), isError: true);
    }
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)?.privacyPolicy ?? "Gizlilik Politikası"),
        content: SingleChildScrollView(
          child: Text(tr('privacy_text'), style: const TextStyle(fontSize: 14)),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final uri = Uri.parse(AppConfig.privacyUrl);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            child: Text(tr('full_text')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)?.close ?? "Kapat"),
          ),
        ],
      ),
    );
  }

  void _showAbout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)?.appInfo ?? AppConfig.appName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.apps, size: 60, color: Color(0xFF6C63FF)),
            const SizedBox(height: 10),
            const Text(AppConfig.appName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(tr('version', {'v': AppConfig.appVersion}), style: const TextStyle(fontSize: 14)),
            Text(tr('developer'), style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 10),
            Text(tr('tagline'), style: const TextStyle(fontSize: 12)),
            const Text("© 2026 DartexAjanda", style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)?.close ?? "Kapat"),
          ),
        ],
      ),
    );
  }

  void _showPasswordChangeDialog() {
    final newPinController = TextEditingController();
    final confirmPinController = TextEditingController();
    String error = '';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text(AppLocalizations.of(context)?.appPassword ?? "Şifre Değiştir"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: newPinController,
                decoration: InputDecoration(
                  hintText: tr('pin_new_hint'),
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmPinController,
                decoration: InputDecoration(
                  hintText: tr('pin_again_hint'),
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
              ),
              if (error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)?.close ?? "İptal"),
            ),
            ElevatedButton(
              onPressed: () async {
                final newPin = newPinController.text;
                final confirmPin = confirmPinController.text;

                if (!RegExp(r'^\d{4}$').hasMatch(newPin)) {
                  setStateDialog(() => error = tr('pin_len'));
                  return;
                }
                if (newPin != confirmPin) {
                  setStateDialog(() => error = tr('pin_mismatch'));
                  return;
                }

                await _storage.write(key: 'user_pin', value: newPin);
                
                if (context.mounted) {
                  Navigator.pop(context);
                  _showSnackBar(tr('pin_changed'));
                }
              },
              child: Text(AppLocalizations.of(context)?.save ?? "Kaydet"),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF6C63FF),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const primaryColor = Color(0xFF6C63FF);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(l10n?.settings ?? "Ayarlar"),
        centerTitle: true,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryColor))
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                const SizedBox(height: 20),
                _buildHeader(l10n?.security ?? "GÜVENLİK"),
                _buildCard([
                  _buildTile(Icons.lock_person_rounded, l10n?.appPassword ?? "Uygulama Şifresi", Colors.orange, onTap: _showPasswordChangeDialog),
                  _buildDivider(),
                  _buildSwitchTile(Icons.fingerprint_rounded, l10n?.biometricLock ?? "Biyometrik Kilit", Colors.blue, _biometricEnabled, (v) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('biometric_enabled', v);
                    setState(() => _biometricEnabled = v);
                  }),
                ]),
                
                if (AppConfig.adsEnabled && !_adsRemoved)
                  _buildHeader(l10n?.ads ?? "REKLAM"),
                if (AppConfig.adsEnabled && !_adsRemoved)
                  _buildCard([
                    _buildTile(
                      Icons.ads_click,
                      l10n?.removeAds ?? "Reklamları Kaldır",
                      Colors.red,
                      onTap: _isPurchasing ? null : _buyRemoveAds,
                    ),
                  ]),
                if (AppConfig.adsEnabled && _adsRemoved)
                  _buildCard([
                    ListTile(
                      leading: const Icon(Icons.check_circle, color: Colors.green),
                      title: Text(l10n?.adsRemoved ?? "Reklamlar Kaldırıldı"),
                      subtitle: Text(l10n?.adsRemovedSubtitle ?? "Uygulama reklamsız kullanımdadır."),
                    ),
                  ]),
                
                _buildHeader(tr('notif_header')),
                _buildCard([
                  _buildTile(Icons.notifications_active, tr('notif_settings'), primaryColor,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => const NotificationSettingsScreen()))),
                  _buildDivider(),
                  _buildTile(Icons.place, tr('pl_title'), Colors.teal,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => const PlacesScreen()))),
                ]),
                _buildHeader(l10n?.backup ?? "YEDEKLEME"),
                _buildCard([
                  _buildTile(Icons.backup, l10n?.backupToDevice ?? "Telefona Yedekle", Colors.green, onTap: _backupToDevice),
                  _buildDivider(),
                  _buildTile(Icons.restore, l10n?.restoreFromBackup ?? "Yedekten Geri Yükle", Colors.orange, onTap: _restoreFromDevice),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Text(tr('backup_scope'),
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ),
                _buildHeader(l10n?.preferences ?? "TERCİHLER"),
                _buildCard([
                  _buildSwitchTile(Icons.dark_mode_rounded, l10n?.darkTheme ?? "Koyu Tema", Colors.amber, _darkMode, (v) {
                    setState(() => _darkMode = v);
                    widget.onThemeChanged(v);
                  }),
                  _buildDivider(),
                  _buildTile(Icons.language, l10n?.appLanguage ?? "Uygulama Dili", Colors.indigo, onTap: _showLanguageDialog),
                ]),
                _buildHeader(l10n?.about ?? "HAKKINDA"),
                _buildCard([
                  _buildTile(Icons.feedback, l10n?.sendFeedback ?? "Geri Bildirim Gönder", Colors.teal, onTap: _sendFeedback),
                  _buildDivider(),
                  _buildTile(Icons.share, l10n?.shareApp ?? "Uygulamayı Paylaş", Colors.blue, onTap: _shareApp),
                  _buildDivider(),
                  _buildTile(Icons.privacy_tip, l10n?.privacyPolicy ?? "Gizlilik Politikası", Colors.purple, onTap: _showPrivacyPolicy),
                  _buildDivider(),
                  _buildTile(Icons.info, l10n?.appInfo ?? "Uygulama Hakkında", Colors.grey, onTap: _showAbout),
                ]),
                const SizedBox(height: 30),
                const Center(child: Text("DartexAjanda • 2026", style: TextStyle(color: Colors.grey))),
                const SizedBox(height: 30),
              ],
            ),
    );
  }

  Widget _buildHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, bottom: 8, top: 15),
      child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: _darkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildTile(IconData icon, String title, Color color, {VoidCallback? onTap}) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color),
      title: Text(title),
      trailing: onTap != null ? const Icon(Icons.chevron_right_rounded) : const SizedBox(
        width: 24, height: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  Widget _buildSwitchTile(IconData icon, String title, Color color, bool value, Function(bool) onChanged) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title),
      trailing: Switch.adaptive(value: value, activeColor: const Color(0xFF6C63FF), onChanged: onChanged),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, indent: 55, endIndent: 15, color: Colors.grey.withOpacity(0.1));
  }
}