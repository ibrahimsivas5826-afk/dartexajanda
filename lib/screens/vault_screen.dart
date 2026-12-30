import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final List<Map<String, String>> _items = [];
  bool _showPasswords = false;
  final _storage = const FlutterSecureStorage();
  static const String _storageKey = 'saved_passwords_secure';

  @override
  void initState() {
    super.initState();
    _loadPasswords();
  }

  void _loadPasswords() async {
    try {
      String? data = await _storage.read(key: _storageKey);
      if (data != null && mounted) {
        final List<dynamic> temp = jsonDecode(data);
        setState(() {
          _items.clear();
          _items.addAll(temp.map((e) => Map<String, String>.from(e)));
        });
      }
    } catch (e) {
      // Şifre çözülemezse (ör. cihaz değişikliği) uygulama çökmesin.
      debugPrint('Kasa okunamadı: $e');
    }
  }

  void _savePasswords() async {
    await _storage.write(key: _storageKey, value: jsonEncode(_items));
  }

  void _addPassword() {
    final l10n = AppLocalizations.of(context);
    final siteController = TextEditingController();
    final usernameController = TextEditingController();
    final passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.addPasswordTitle ?? 'Şifre Ekle', style: const TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: siteController,
              decoration: InputDecoration(
                hintText: l10n?.siteAppName ?? 'Site / Uygulama Adı',
                prefixIcon: const Icon(Icons.language, size: 18),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: usernameController,
              decoration: InputDecoration(
                hintText: l10n?.usernameEmail ?? 'Kullanıcı Adı / E-posta',
                prefixIcon: const Icon(Icons.person, size: 18),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: passwordController,
              decoration: InputDecoration(
                hintText: l10n?.password ?? 'Şifre',
                prefixIcon: const Icon(Icons.lock, size: 18),
                isDense: true,
              ),
              obscureText: true,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'İptal', style: const TextStyle(fontSize: 13)),
          ),
          ElevatedButton(
            onPressed: () {
              if (siteController.text.trim().isNotEmpty) {
                setState(() {
                  _items.insert(0, {
                    'site': siteController.text.trim(),
                    'username': usernameController.text.trim(),
                    'password': passwordController.text,
                  });
                });
                _savePasswords();
                Navigator.pop(context);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text(l10n?.passwordSaved ?? 'Şifre kaydedildi!'), duration: const Duration(seconds: 1)),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
            ),
            child: Text(l10n?.save ?? 'Kaydet', style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  void _editPassword(int index) {
    final l10n = AppLocalizations.of(context);
    final item = _items[index];
    final siteController = TextEditingController(text: item['site']);
    final usernameController = TextEditingController(text: item['username']);
    final passwordController = TextEditingController(text: item['password']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.editPasswordTitle ?? 'Şifre Düzenle', style: const TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: siteController,
              decoration: InputDecoration(
                hintText: l10n?.siteAppName ?? 'Site / Uygulama Adı',
                prefixIcon: const Icon(Icons.language, size: 18),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: usernameController,
              decoration: InputDecoration(
                hintText: l10n?.usernameEmail ?? 'Kullanıcı Adı / E-posta',
                prefixIcon: const Icon(Icons.person, size: 18),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: passwordController,
              decoration: InputDecoration(
                hintText: l10n?.password ?? 'Şifre',
                prefixIcon: const Icon(Icons.lock, size: 18),
                isDense: true,
              ),
              obscureText: true,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'İptal', style: const TextStyle(fontSize: 13)),
          ),
          ElevatedButton(
            onPressed: () {
              if (siteController.text.trim().isNotEmpty) {
                setState(() {
                  _items[index] = {
                    'site': siteController.text.trim(),
                    'username': usernameController.text.trim(),
                    'password': passwordController.text,
                  };
                });
                _savePasswords();
                Navigator.pop(context);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text(l10n?.passwordUpdated ?? 'Şifre güncellendi!'), duration: const Duration(seconds: 1)),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
            ),
            child: Text(l10n?.update ?? 'Güncelle', style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  void _deletePassword(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.delete, style: const TextStyle(fontSize: 16)),
        content: Text(tr('pw_delete_msg'), style: const TextStyle(fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel, style: const TextStyle(fontSize: 13)),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _items.removeAt(index);
              });
              _savePasswords();
              Navigator.pop(context);
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(content: Text(tr('pw_deleted')), duration: const Duration(seconds: 1)),
              );
            },
            child: Text(AppLocalizations.of(context)!.delete, style: const TextStyle(color: Colors.red, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Timer? _clipboardTimer;

  @override
  void dispose() {
    _clipboardTimer?.cancel();
    super.dispose();
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    // Kopyalanan şifre panoda kalmasın: 30 sn sonra temizle.
    _clipboardTimer?.cancel();
    _clipboardTimer = Timer(const Duration(seconds: 30), () async {
      final current = await Clipboard.getData(Clipboard.kTextPlain);
      if (current?.text == text) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('pw_copied')), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(l10n?.passwordManager ?? 'Şifre Yöneticisi', style: const TextStyle(fontSize: 16)),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_showPasswords ? Icons.visibility_off : Icons.visibility, size: 20),
            onPressed: () {
              setState(() {
                _showPasswords = !_showPasswords;
              });
            },
            tooltip: l10n?.showHidePasswords ?? 'Şifreleri Göster/Gizle',
          ),
        ],
      ),
      body: _items.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 60, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(l10n?.noPasswordsYet ?? 'Henüz şifre kaydedilmemiş', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(l10n?.addPasswordButton ?? '+ butonuna tıklayarak şifre ekleyin',
                      style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListTile(
                    dense: true,
                    visualDensity: const VisualDensity(vertical: -2),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF6C63FF),
                      radius: 18,
                      child: Text(
                        (item['site']!.isEmpty ? '?' : item['site']![0].toUpperCase()),
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(
                      item['site']!,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['username']!,
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              _showPasswords ? item['password']! : '••••••••',
                              style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _copyToClipboard(item['password']!),
                              child: const Icon(Icons.copy, size: 14, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: PopupMenuButton(
                      icon: const Icon(Icons.more_vert, size: 18),
                      itemBuilder: (context) => [
                        PopupMenuItem(value: 'edit', child: Text(l10n?.edit ?? 'Düzenle', style: const TextStyle(fontSize: 13))),
                        PopupMenuItem(value: 'delete', child: Text(l10n?.delete ?? 'Sil', style: const TextStyle(fontSize: 13, color: Colors.red))),
                      ],
                      onSelected: (value) {
                        if (value == 'edit') {
                          _editPassword(index);
                        } else if (value == 'delete') {
                          _deletePassword(index);
                        }
                      },
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: "fab_vault",
        backgroundColor: const Color(0xFF6C63FF),
        onPressed: _addPassword,
        child: const Icon(Icons.add, color: Colors.white, size: 24),
      ),
    );
  }
}