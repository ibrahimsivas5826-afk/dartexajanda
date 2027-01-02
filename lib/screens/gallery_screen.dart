import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  Map<String, List<Map<String, dynamic>>> _folders = {};
  // Dahili anahtarlar, dile bağlı değil
  static const String _allKey = '__all__';
  static const String _defaultAlbumKey = 'Genel'; // Eski kullanıcılarla uyum

  String _currentFolder = _allKey;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('gallery_items');
    if (data != null) {
      final Map<String, dynamic> temp = jsonDecode(data);
      final Map<String, List<Map<String, dynamic>>> tempFolders = {};
      temp.forEach((key, value) {
        tempFolders[key] = List<Map<String, dynamic>>.from(value);
      });
      if (mounted) {
        setState(() {
          _folders = tempFolders;
          // Eğer eski kullanıcıda 'Genel' yoksa ekle
          if (!_folders.containsKey(_defaultAlbumKey)) {
            _folders[_defaultAlbumKey] = [];
          }
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _folders[_defaultAlbumKey] = [];
        });
      }
    }
    _saveData();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gallery_items', jsonEncode(_folders));
  }

  String _displayFolderName(String folderKey) {
    final l10n = AppLocalizations.of(context);
    if (folderKey == _defaultAlbumKey) {
      return l10n?.defaultAlbum ?? 'Genel';
    }
    return folderKey;
  }

  String _displayAll() {
    final l10n = AppLocalizations.of(context);
    return l10n?.allFiles ?? 'Tümü';
  }

  Future<void> _createFolder() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.newAlbum ?? 'Yeni Albüm', style: const TextStyle(fontSize: 16)),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: l10n?.albumName ?? 'Albüm adı', isDense: true),
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'İptal', style: const TextStyle(fontSize: 13)),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                final newFolder = controller.text.trim();
                if (!_folders.containsKey(newFolder)) {
                  setState(() {
                    _folders[newFolder] = [];
                  });
                  _saveData();
                }
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
            ),
            child: Text(l10n?.create ?? 'Oluştur', style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source);
    if (image == null) return;
    if (!mounted) return;
    
    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final savePath = '${dir.path}/$fileName';
    await File(image.path).copy(savePath);
    // Seçici/kamera geçici kopyasını sil; uygulamada yalnızca özel kopya kalsın.
    try {
      final tmp = await getTemporaryDirectory();
      if (image.path.startsWith(tmp.path)) await File(image.path).delete();
    } catch (_) {}

    await _showFolderPicker(savePath, 'image');
  }

  Future<void> _pickDocument() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles();
    if (result != null) {
      final file = result.files.first;
      if (file.path == null) return;
      
      final dir = await getApplicationDocumentsDirectory();
      final docDir = Directory('${dir.path}/documents');
      if (!await docDir.exists()) {
        await docDir.create(recursive: true);
      }
      
      final fileName = 'doc_${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      final savePath = '${docDir.path}/$fileName';
      await File(file.path!).copy(savePath);
      
      await _showFolderPicker(savePath, 'document');
    }
  }

  Future<void> _showFolderPicker(String filePath, String type) async {
    final l10n = AppLocalizations.of(context);
    var added = false;
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.selectAlbum ?? 'Albüm Seç', style: const TextStyle(fontSize: 16)),
        content: SizedBox(
          width: double.minPositive,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _folders.keys.length,
            itemBuilder: (context, index) {
              final folderKey = _folders.keys.toList()[index];
              return ListTile(
                dense: true,
                leading: const Icon(Icons.folder, size: 20),
                title: Text(_displayFolderName(folderKey), style: const TextStyle(fontSize: 13)),
                onTap: () {
                  added = true;
                  setState(() {
                    _folders[folderKey]!.add({
                      'path': filePath,
                      'type': type,
                    });
                  });
                  _saveData();
                  Navigator.pop(context);
                  if (!mounted) return;
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(content: Text(l10n?.fileAdded ?? 'Dosya eklendi!'), duration: const Duration(seconds: 1)),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'İptal', style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
    // Albüm seçilmediyse gizli kopya telefonda kalmasın.
    if (!added) await _deleteFile(filePath);
  }

  /// Dosyanın uygulamadaki kopyasını siler.
  static Future<void> _deleteFile(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));

  /// Albüm listesi: seçme, yeniden adlandırma, silme.
  Future<void> _openAlbums() async {
    final l10n = AppLocalizations.of(context);
    final total = _folders.values.fold<int>(0, (n, l) => n + l.length);
    final action = await showModalBottomSheet<(String, String)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.7),
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: Text(_displayAll()),
                trailing: Text('$total'),
                selected: _currentFolder == _allKey,
                onTap: () => Navigator.pop(c, ('open', _allKey)),
              ),
              for (final key in _folders.keys)
                ListTile(
                  leading: const Icon(Icons.folder),
                  title: Text(_displayFolderName(key)),
                  subtitle: Text(tr('album_count', {'n': _folders[key]!.length})),
                  selected: _currentFolder == key,
                  onTap: () => Navigator.pop(c, ('open', key)),
                  trailing: key == _defaultAlbumKey
                      ? null
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            tooltip: tr('album_rename'),
                            onPressed: () => Navigator.pop(c, ('rename', key)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            tooltip: tr('album_delete'),
                            onPressed: () => Navigator.pop(c, ('delete', key)),
                          ),
                        ]),
                ),
              ListTile(
                leading: const Icon(Icons.create_new_folder),
                title: Text(l10n?.newAlbum ?? 'Yeni Albüm'),
                onTap: () => Navigator.pop(c, ('new', '')),
              ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action.$1) {
      case 'open':
        setState(() => _currentFolder = action.$2);
      case 'rename':
        await _renameAlbum(action.$2);
      case 'delete':
        await _deleteAlbum(action.$2);
      case 'new':
        await _createFolder();
    }
  }

  Future<void> _deleteAlbum(String key) async {
    final l10n = AppLocalizations.of(context);
    final count = _folders[key]?.length ?? 0;
    final choice = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('album_delete')),
        content: Text(count == 0
            ? tr('album_delete_empty', {'a': key})
            : tr('album_delete_full', {'a': key, 'n': count})),
        actionsOverflowButtonSpacing: 4,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(l10n?.cancel ?? 'İptal'),
          ),
          if (count > 0)
            TextButton(
              onPressed: () => Navigator.pop(c, 'move'),
              child: Text(tr('album_move', {'a': _displayFolderName(_defaultAlbumKey)})),
            ),
          TextButton(
            onPressed: () => Navigator.pop(c, 'delete'),
            child: Text(count == 0 ? (l10n?.delete ?? 'Sil') : tr('album_delete_with_files'),
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    final items = _folders[key] ?? const <Map<String, dynamic>>[];
    setState(() {
      _folders.remove(key);
      if (choice == 'move') _folders.putIfAbsent(_defaultAlbumKey, () => []).addAll(items);
      if (_currentFolder == key) _currentFolder = _allKey;
    });
    await _saveData();
    if (choice == 'delete') {
      for (final i in items) {
        await _deleteFile(i['path'] as String);
      }
    }
    if (mounted) _toast(tr('album_deleted', {'a': key}));
  }

  Future<void> _renameAlbum(String key) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: key);
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('album_rename')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n?.albumName ?? 'Albüm adı'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l10n?.cancel ?? 'İptal')),
          TextButton(
            onPressed: () => Navigator.pop(c, controller.text.trim()),
            child: Text(l10n?.save ?? 'Kaydet'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || name == key || !mounted) return;
    if (name == _allKey || _folders.containsKey(name)) {
      _toast(tr('album_exists'));
      return;
    }
    setState(() {
      // Sıra değişmesin.
      _folders = {for (final e in _folders.entries) e.key == key ? name : e.key: e.value};
      if (_currentFolder == key) _currentFolder = name;
    });
    await _saveData();
  }

  void _deleteItem(String folderName, int index) {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.delete ?? 'Sil', style: const TextStyle(fontSize: 16)),
        content: Text(l10n?.deleteConfirmMessage ?? 'Bu dosyayı silmek istediğinize emin misiniz?', style: const TextStyle(fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'İptal', style: const TextStyle(fontSize: 13)),
          ),
          TextButton(
            onPressed: () async {
              final removedPath = _folders[folderName]![index]['path'] as String;
              setState(() {
                _folders[folderName]!.removeAt(index);
              });
              _saveData();
              // Dosyanın kendisini de sil (depolama dolmasın, gizlilik için).
              await _deleteFile(removedPath);
              if (!context.mounted) return;
              Navigator.pop(context);
              if (!mounted) return;
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(content: Text(l10n?.fileDeleted ?? 'Dosya silindi!'), duration: const Duration(seconds: 1)),
              );
            },
            child: Text(l10n?.delete ?? 'Sil', style: const TextStyle(color: Colors.red, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getCurrentItems() {
    if (_currentFolder == _allKey) {
      List<Map<String, dynamic>> allItems = [];
      _folders.forEach((key, value) {
        allItems.addAll(value);
      });
      return allItems;
    }
    return _folders[_currentFolder] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentItems = _getCurrentItems();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          _currentFolder == _allKey
              ? _displayAll()
              : _displayFolderName(_currentFolder),
          style: const TextStyle(fontSize: 16),
        ),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        actions: [
          if (_currentFolder != _allKey && _currentFolder != _defaultAlbumKey)
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 22),
              onPressed: () => _deleteAlbum(_currentFolder),
              tooltip: tr('album_delete'),
            ),
          IconButton(
            icon: const Icon(Icons.folder, size: 22),
            onPressed: _openAlbums,
            tooltip: tr('albums'),
          ),
          IconButton(
            icon: const Icon(Icons.create_new_folder, size: 22),
            onPressed: _createFolder,
            tooltip: l10n?.newAlbum ?? 'Yeni Albüm',
          ),
        ],
      ),
      body: currentItems.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.photo_library, size: 60, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(l10n?.noFilesYet ?? 'Henüz dosya yok', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(l10n?.addFileHint ?? '+ butonuna tıklayarak fotoğraf veya belge ekleyin',
                      style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 1,
              ),
              itemCount: currentItems.length,
              itemBuilder: (context, index) {
                final item = currentItems[index];
                final path = item['path'] as String;
                final type = item['type'] as String;
                final isImage = type == 'image';
                
                String folderName = _currentFolder;
                int realIndex = index;
                if (_currentFolder == _allKey) {
                  for (var folder in _folders.keys) {
                    final idx = _folders[folder]!.indexWhere((e) => e['path'] == path);
                    if (idx != -1) {
                      folderName = folder;
                      realIndex = idx;
                      break;
                    }
                  }
                }
                
                return Stack(
                  children: [
                    GestureDetector(
                      onTap: () => isImage
                          ? _openImageViewer(currentItems.where((e) => e['type'] == 'image').map((e) => e['path'] as String).toList(), path)
                          : _openFile(path),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[200],
                        ),
                        child: isImage
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(path),
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  cacheWidth: 360,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Icon(Icons.broken_image, color: Colors.grey, size: 32),
                                  ),
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _getIconForFile(path),
                                    size: 40,
                                    color: const Color(0xFF6C63FF),
                                  ),
                                  const SizedBox(height: 4),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: Text(
                                      _displayName(path),
                                      style: const TextStyle(fontSize: 10),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      left: 4,
                      child: GestureDetector(
                        onTap: () => _shareItem(path),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.share, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => _deleteItem(folderName, realIndex),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, size: 18, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: "fab_gallery",
        onPressed: () {
          showModalBottomSheet(
            context: context,
            builder: (context) => SafeArea(
              child: Wrap(
                children: [
                  ListTile(
                    leading: const Icon(Icons.camera_alt),
                    title: Text(l10n?.takePhoto ?? 'Fotoğraf Çek', style: const TextStyle(fontSize: 14)),
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library),
                    title: Text(l10n?.chooseFromGallery ?? 'Galeriden Fotoğraf Seç', style: const TextStyle(fontSize: 14)),
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.insert_drive_file),
                    title: Text(l10n?.addDocument ?? 'Belge Ekle (PDF, Word, Excel)', style: const TextStyle(fontSize: 14)),
                    onTap: () {
                      Navigator.pop(context);
                      _pickDocument();
                    },
                  ),
                ],
              ),
            ),
          );
        },
        backgroundColor: const Color(0xFF6C63FF),
        child: const Icon(Icons.add, color: Colors.white, size: 24),
      ),
    );
  }

  IconData _getIconForFile(String path) {
    final ext = path.toLowerCase().split('.').last;
    switch (ext) {
      case 'pdf': return Icons.picture_as_pdf;
      case 'doc': case 'docx': return Icons.description;
      case 'xls': case 'xlsx': return Icons.table_chart;
      default: return Icons.insert_drive_file;
    }
  }

  void _openFile(String path) {
    OpenFile.open(path);
  }

  /// "doc_1700000000000_rapor.pdf" -> "rapor.pdf"; görseller için dosya adı.
  String _displayName(String path) {
    final name = path.split('/').last;
    return name.replaceFirst(RegExp(r'^doc_\d+_'), '');
  }

  Future<void> _shareItem(String path) async {
    if (!await File(path).exists()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('file_missing'))),
      );
      return;
    }
    try {
      await Share.shareXFiles([XFile(path)]);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('share_failed', {'e': e}))),
      );
    }
  }

  void _openImageViewer(List<String> paths, String current) {
    final initial = paths.indexOf(current);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ImageViewerPage(
          paths: paths,
          initialIndex: initial < 0 ? 0 : initial,
          onShare: _shareItem,
        ),
      ),
    );
  }
}

/// Tam ekran fotoğraf görüntüleyici (yakınlaştırma + paylaş).
class _ImageViewerPage extends StatefulWidget {
  final List<String> paths;
  final int initialIndex;
  final Future<void> Function(String path) onShare;

  const _ImageViewerPage({
    required this.paths,
    required this.initialIndex,
    required this.onShare,
  });

  @override
  State<_ImageViewerPage> createState() => _ImageViewerPageState();
}

class _ImageViewerPageState extends State<_ImageViewerPage> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} / ${widget.paths.length}', style: const TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: tr('send'),
            onPressed: () => widget.onShare(widget.paths[_index]),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.paths.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(
            child: Image.file(
              File(widget.paths[i]),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image, color: Colors.white54, size: 64),
            ),
          ),
        ),
      ),
    );
  }
}
