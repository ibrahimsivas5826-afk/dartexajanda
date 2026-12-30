import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'services/notification_service.dart';
import 'services/place_store.dart';
import 'services/reminder_store.dart';
import 'services/shopping_store.dart';
import 'l10n/app_localizations.dart';
import 'l10n/tr.dart';
import 'screens/home_screen.dart';
import 'services/admob_service.dart';
import 'config/app_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.adsEnabled) {
    MobileAds.instance.initialize();
  }
  await _prepare();
  runApp(const DatexApp());
}

/// Kayıtları okur ve bildirimleri tazeler. Buradaki bir hata uygulamanın açılmasını engellemez.
Future<void> _prepare() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    appLang = prefs.getString('app_language') ?? 'tr';
    // Yapay zekâ sohbeti kaldırıldı; eski konuşmalar cihazda kalmasın.
    await prefs.remove('chat_history');
    await ReminderStore.instance.load();
    await ShoppingStore.instance.load();
    await prefs.remove('sync_system_calendar');
    ReminderStore.instance.listenToBackground();
    await NotificationService().init();
    unawaited(NotificationService().syncAll(ReminderStore.instance.events));
    unawaited(ReminderStore.instance.cleanPhoneCalendar());
    await PlaceStore.instance.load();
    unawaited(PlaceStore.instance.sync(force: true));
  } catch (e) {
    debugPrint('Açılış hazırlığı hatası: $e');
  }
}

class DatexApp extends StatefulWidget {
  const DatexApp({super.key});

  static void restartApp(BuildContext context) {
    context.findAncestorStateOfType<_DatexAppState>()?.restart();
  }

  @override
  State<DatexApp> createState() => _DatexAppState();
}

class _DatexAppState extends State<DatexApp> {
  Key _appKey = UniqueKey();
  bool _isDarkMode = false;
  Locale _locale = const Locale('tr');

  Future<void> restart() async {
    await _loadSettings();
    setState(() {
      _appKey = UniqueKey();
    });
  }

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final darkMode = prefs.getBool('dark_mode') ?? false;
    final langCode = prefs.getString('app_language') ?? 'tr';
    appLang = langCode;
    setState(() {
      _isDarkMode = darkMode;
      _locale = Locale(langCode);
    });
  }

  void toggleTheme(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isDarkMode = isDark);
    await prefs.setBool('dark_mode', isDark);
  }


  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      key: _appKey,
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      locale: _locale,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: const Color(0xFF6C63FF),
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF6C63FF),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF6C63FF),
        scaffoldBackgroundColor: const Color(0xFF121212),
        cardTheme: const CardThemeData(
          color: Color(0xFF1E1E1E),
          elevation: 2,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1F1F1F),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF1F1F1F),
          selectedItemColor: Color(0xFFBB86FC),
          unselectedItemColor: Colors.grey,
        ),
      ),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('tr'),
        Locale('en'),
        Locale('de'),
        Locale('ru'),
      ],
      home: AuthWrapper(
        isDarkMode: _isDarkMode,
        onThemeChanged: toggleTheme,
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  final bool isDarkMode;
  final Function(bool) onThemeChanged;

  const AuthWrapper({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
  });

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final LocalAuthentication auth = LocalAuthentication();
  final _storage = const FlutterSecureStorage();
  final TextEditingController _pinController = TextEditingController();

  bool _isAuthenticated = false;
  bool _isLoading = true;
  String _error = '';
  bool _showPin = false;
  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  @override
  void initState() {
    super.initState();
    _checkBiometricPreference();
    AdMobService.loadInterstitialAd();
  }

  Future<void> _checkBiometricPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final bool biometricEnabled = prefs.getBool('biometric_enabled') ?? false;

    if (biometricEnabled) {
      _authenticateWithBiometrics();
    } else {
      await _checkOrCreatePin();
    }
  }

  Future<void> _checkOrCreatePin() async {
    final savedPin = await _storage.read(key: 'user_pin');
    if (savedPin == null) {
      final newPin = await _showCreatePinDialog();
      if (newPin != null && newPin.isNotEmpty) {
        await _storage.write(key: 'user_pin', value: newPin);
        setState(() {
          _isAuthenticated = true;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _showPin = true;
        });
      }
    } else {
      setState(() {
        _isLoading = false;
        _showPin = true;
      });
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    final l10n = AppLocalizations.of(context);
    try {
      final bool canAuthenticateWithBiometrics = await auth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await auth.isDeviceSupported();

      if (!canAuthenticate) {
        // Cihazda biyometrik/ekran kilidi yoksa PIN ile devam et (kilidi atlama).
        await _checkOrCreatePin();
        return;
      }

      final bool didAuthenticate = await auth.authenticate(
        localizedReason: tr('bio_reason'),
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );

      if (didAuthenticate) {
        setState(() {
          _isAuthenticated = true;
          _isLoading = false;
        });
      } else {
        final savedPin = await _storage.read(key: 'user_pin');
        if (savedPin == null) {
          final newPin = await _showCreatePinDialog();
          if (newPin != null && newPin.isNotEmpty) {
            await _storage.write(key: 'user_pin', value: newPin);
            setState(() {
              _isAuthenticated = true;
              _isLoading = false;
            });
          } else {
            setState(() {
              _isLoading = false;
              _showPin = true;
            });
          }
        } else {
          setState(() {
            _isLoading = false;
            _showPin = true;
            _error = '';
          });
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _showPin = true;
        _error = '${l10n?.biometricLock ?? "Biyometrik"} hata: $e';
      });
    }
  }

  Future<void> _verifyPin() async {
    final l10n = AppLocalizations.of(context);
    final enteredPin = _pinController.text.trim();
    if (enteredPin.isEmpty) {
      setState(() => _error = l10n?.enterPin ?? 'Lütfen PIN girin.');
      return;
    }

    final now = DateTime.now();
    if (_lockedUntil != null && now.isBefore(_lockedUntil!)) {
      final left = _lockedUntil!.difference(now).inSeconds + 1;
      setState(() => _error = tr('pin_wait', {'s': left}));
      _pinController.clear();
      return;
    }

    final savedPin = await _storage.read(key: 'user_pin');

    if (savedPin == null) {
      final newPin = await _showCreatePinDialog();
      if (newPin != null && newPin.isNotEmpty) {
        await _storage.write(key: 'user_pin', value: newPin);
        setState(() {
          _isAuthenticated = true;
          _isLoading = false;
        });
      }
      return;
    }

    if (enteredPin == savedPin) {
      _failedAttempts = 0;
      setState(() {
        _isAuthenticated = true;
        _isLoading = false;
      });
    } else {
      _failedAttempts++;
      if (_failedAttempts >= 5) {
        _failedAttempts = 0;
        _lockedUntil = DateTime.now().add(const Duration(seconds: 30));
        setState(() => _error = tr('pin_wait', {'s': 30}));
      } else {
        setState(() => _error = tr('pin_wrong'));
      }
      _pinController.clear();
    }
  }

  Future<String?> _showCreatePinDialog() async {
    final l10n = AppLocalizations.of(context);
    final newPinController = TextEditingController();
    final confirmPinController = TextEditingController();
    String? errorMsg;

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) => AlertDialog(
            title: Text(l10n?.welcome ?? 'Hoş Geldiniz'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n?.setPinDescription ?? 'Uygulamaya erişmek için 4 haneli bir PIN belirleyin.'),
                const SizedBox(height: 12),
                TextField(
                  controller: newPinController,
                  decoration: InputDecoration(
                    labelText: l10n?.newPin ?? 'Yeni PIN',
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
                    labelText: l10n?.confirmPin ?? 'PIN Tekrar',
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                ),
                if (errorMsg != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      errorMsg!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n?.cancel ?? 'İptal'),
              ),
              ElevatedButton(
                onPressed: () {
                  final pin1 = newPinController.text.trim();
                  final pin2 = confirmPinController.text.trim();
                  if (pin1.length != 4) {
                    setStateDialog(() => errorMsg = l10n?.pinFourDigitError ?? 'PIN 4 haneli olmalıdır.');
                    return;
                  }
                  if (pin1 != pin2) {
                    setStateDialog(() => errorMsg = l10n?.pinMismatchError ?? 'PIN\'ler eşleşmiyor.');
                    return;
                  }
                  Navigator.pop(context, pin1);
                },
                child: Text(l10n?.save ?? 'Kaydet'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (_isAuthenticated) {
      return HomeScreen(
        onThemeChanged: widget.onThemeChanged,
        isDarkMode: widget.isDarkMode,
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.isDarkMode
                ? [const Color(0xFF1A1A1A), const Color(0xFF000000)]
                : [const Color(0xFF6C63FF), const Color(0xFF4B45B2)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, size: 80, color: Colors.white),
                const SizedBox(height: 24),
                const Text(
                  'DartexAjanda',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 48),
                if (_isLoading)
                  const CircularProgressIndicator(color: Colors.white)
                else if (_showPin) ...[
                  Text(
                    l10n?.enterPin ?? 'PIN Kodunu Girin',
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 200,
                    child: TextField(
                      controller: _pinController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 8),
                      decoration: InputDecoration(
                        hintText: '****',
                        hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                        enabledBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: Colors.white),
                        ),
                        focusedBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: Colors.white, width: 2),
                        ),
                        counterText: '',
                      ),
                      onSubmitted: (_) => _verifyPin(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _error,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 14),
                      ),
                    ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _verifyPin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF6C63FF),
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                    ),
                    child: Text(l10n?.signIn ?? 'Giriş Yap'),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _showPin = false;
                        _isLoading = true;
                        _error = '';
                      });
                      _authenticateWithBiometrics();
                    },
                    child: Text(
                      l10n?.useFingerprint ?? 'Parmak izi kullan',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ] else ...[
                  if (_error.isNotEmpty)
                    Text(
                      _error,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _isLoading = true;
                        _error = '';
                      });
                      _authenticateWithBiometrics();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF6C63FF),
                    ),
                    child: Text(l10n?.retry ?? 'Tekrar Dene'),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _showPin = true;
                        _error = '';
                      });
                    },
                    child: Text(
                      l10n?.pinLogin ?? 'PIN ile giriş yap',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}