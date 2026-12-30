import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr.dart';
import '../logic/place_logic.dart';
import '../services/device_service.dart';
import '../services/place_store.dart';
import 'places_screen.dart';

/// Haritada alan oluşturma: harita kaydırılır, iğne ortada kalır, genişlik çubukla ayarlanır.
class PlaceEditScreen extends StatefulWidget {
  final Place? existing;
  const PlaceEditScreen({super.key, this.existing});

  /// Testlerde internete çıkmamak için değiştirilir.
  static TileProvider Function() tiles =
      () => NetworkTileProvider(headers: {'User-Agent': AppConfig.mapUserAgent});

  @override
  State<PlaceEditScreen> createState() => _PlaceEditScreenState();
}

class _PlaceEditScreenState extends State<PlaceEditScreen> {
  final _map = MapController();
  final _name = TextEditingController();
  final _search = TextEditingController();
  late final TileProvider _tiles = PlaceEditScreen.tiles();
  late String _icon;
  late double _radius;
  late LatLng _center;
  late double _zoom;

  /// Kullanıcı bir yer seçti mi? (yalnızca ülke görünümündeyken kaydetmeyi önler)
  late bool _chosen;
  bool _busy = false;
  List<(String, double, double)>? _results;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final last = PlaceStore.instance.places.lastOrNull;
    _icon = placeIcons.contains(e?['icon']) ? e!['icon'] as String : _nextIcon();
    _name.text = (e?['name'] ?? tr('pl_$_icon')).toString();
    _radius = e == null ? defaultRadius : radiusOf(e);
    _chosen = e != null;
    final from = e ?? last;
    // Hiç bilgi yoksa Türkiye'nin tamamı.
    _center = from == null
        ? const LatLng(39.0, 35.2)
        : LatLng((from['lat'] as num).toDouble(), (from['lng'] as num).toDouble());
    _zoom = from == null ? 5 : (e == null ? 13 : zoomForRadius(_radius, _center.latitude, 360));
    if (e == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToMe(quiet: true));
    }
  }

  /// Henüz eklenmemiş ilk tür (önce Ev, sonra İş...).
  static String _nextIcon() {
    final used = {for (final p in PlaceStore.instance.places) p['icon']};
    return placeIcons.firstWhere((i) => !used.contains(i), orElse: () => 'pin');
  }

  @override
  void dispose() {
    _map.dispose();
    _name.dispose();
    _search.dispose();
    super.dispose();
  }

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));

  void _moveTo(LatLng to) {
    final width = MediaQuery.sizeOf(context).width;
    _map.move(to, zoomForRadius(_radius, to.latitude, width));
    setState(() {
      _center = to;
      _chosen = true;
    });
  }

  Future<void> _goToMe({bool quiet = false}) async {
    if (quiet) {
      if (!(await DeviceService.placeStatus()).fine) return;
    } else if (!await askLocation(context)) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    final here = await DeviceService.currentLocation();
    if (!mounted) return;
    setState(() => _busy = false);
    // Beklerken kullanıcı haritadan seçtiyse yerini değiştirme.
    if (quiet && _chosen) return;
    if (here == null) {
      if (!quiet) _toast(tr('pl_no_location'));
      return;
    }
    _moveTo(LatLng(here.$1, here.$2));
  }

  Future<void> _find() async {
    final q = _search.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final found = await DeviceService.searchAddress(q);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _results = found == null || found.length < 2 ? null : found;
    });
    if (found == null) {
      _toast(tr('pl_search_fail'));
    } else if (found.isEmpty) {
      _toast(tr('pl_search_none'));
    } else if (found.length == 1) {
      _moveTo(LatLng(found.first.$2, found.first.$3));
    }
  }

  void _setRadius(double r) {
    setState(() => _radius = r);
    if (_chosen) {
      _map.move(_center, zoomForRadius(r, _center.latitude, MediaQuery.sizeOf(context).width));
    }
  }

  void _setIcon(String icon) {
    final auto = _name.text.trim().isEmpty ||
        placeIcons.any((i) => tr('pl_$i') == _name.text.trim());
    setState(() {
      _icon = icon;
      if (auto) _name.text = icon == 'pin' ? '' : tr('pl_$icon');
    });
  }

  Future<void> _save() async {
    if (!_chosen) return _toast(tr('pl_far'));
    if (_busy) return;
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    final name = _name.text.trim();
    final id = await PlaceStore.instance.savePlace({
      ...?widget.existing,
      'name': name.isEmpty ? tr('pl_$_icon') : name,
      'icon': _icon,
      'lat': _center.latitude,
      'lng': _center.longitude,
      'r': _radius,
    });
    if (navigator.mounted) navigator.pop(id);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = '${widget.existing!['name']}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(tr('pl_delete_msg', {'p': name})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l10n.cancel)),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l10n.delete)),
        ],
      ),
    );
    if (ok != true) return;
    final undo = await PlaceStore.instance.deletePlace(widget.existing!['id'] as int);
    navigator.pop();
    messenger.showSnackBar(SnackBar(
      content: Text(tr('pl_deleted', {'p': name})),
      behavior: SnackBarBehavior.floating,
      action: SnackBarAction(label: tr('undo'), onPressed: undo),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(widget.existing == null ? 'pl_new' : 'pl_edit'),
            style: const TextStyle(fontSize: 18)),
        actions: [
          if (widget.existing != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.delete,
              onPressed: _delete,
            ),
        ],
      ),
      body: Column(children: [
        Expanded(child: _buildMap(context)),
        _buildPanel(context, l10n),
      ]),
    );
  }

  Widget _buildMap(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const color = Color(0xFF6C63FF);
    return Stack(children: [
      FlutterMap(
        mapController: _map,
        options: MapOptions(
          initialCenter: _center,
          initialZoom: _zoom,
          minZoom: 3,
          maxZoom: 18,
          interactionOptions:
              const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
          onTap: (_, point) => _moveTo(point),
          onPositionChanged: (camera, byHand) {
            if (!byHand) return;
            setState(() {
              _center = camera.center;
              if (camera.zoom >= 11) _chosen = true;
            });
          },
        ),
        children: [
          TileLayer(
            urlTemplate: AppConfig.mapTileUrl,
            maxNativeZoom: 19,
            tileProvider: _tiles,
          ),
          CircleLayer(circles: [
            CircleMarker(
              point: _center,
              radius: _radius,
              useRadiusInMeter: true,
              color: color.withValues(alpha: 0.22),
              borderColor: color,
              borderStrokeWidth: 2.5,
            ),
          ]),
        ],
      ),
      // İğnenin ucu tam ortada.
      const IgnorePointer(
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: 40),
            child: Icon(Icons.location_on, size: 44, color: Color(0xFFD32F2F)),
          ),
        ),
      ),
      Positioned(
        left: 10,
        right: 10,
        top: 10,
        child: Material(
          elevation: 3,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _find(),
              decoration: InputDecoration(
                hintText: tr('pl_search'),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                suffixIcon: _busy
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : IconButton(
                        icon: const Icon(Icons.search), tooltip: tr('search'), onPressed: _find),
              ),
            ),
            for (final r in _results ?? const <(String, double, double)>[])
              ListTile(
                dense: true,
                leading: const Icon(Icons.place_outlined),
                title: Text(r.$1, maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () {
                  setState(() => _results = null);
                  _moveTo(LatLng(r.$2, r.$3));
                },
              ),
          ]),
        ),
      ),
      Positioned(
        right: 10,
        bottom: 30,
        child: FloatingActionButton.small(
          heroTag: 'fab_me',
          tooltip: tr('pl_my_location'),
          onPressed: _busy ? null : _goToMe,
          child: const Icon(Icons.my_location),
        ),
      ),
      if (!_chosen)
        Positioned(
          left: 10,
          right: 70,
          bottom: 30,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.inverseSurface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(tr('pl_move_hint'), style: TextStyle(color: scheme.onInverseSurface)),
            ),
          ),
        ),
      // Lisans gereği her zaman görünür.
      Positioned(
        right: 0,
        bottom: 0,
        child: GestureDetector(
          onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright'),
              mode: LaunchMode.externalApplication),
          child: Container(
            color: Colors.white.withValues(alpha: 0.8),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: const Text('© OpenStreetMap contributors',
                textScaler: TextScaler.noScaling,
                style: TextStyle(fontSize: 11, color: Color(0xFF0B57D0))),
          ),
        ),
      ),
    ]);
  }

  Widget _buildPanel(BuildContext context, AppLocalizations l10n) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final i in placeIcons)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: Icon(placeIcon(i), size: 18),
                      showCheckmark: false,
                      label: Text(tr('pl_$i')),
                      selected: _icon == i,
                      onSelected: (_) => _setIcon(i),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr('pl_name'),
                isDense: true,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Text(tr('pl_radius', {'r': formatRadius(_radius)}),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            Slider(
              value: _radius,
              min: minRadius,
              max: maxRadius,
              divisions: 18,
              label: formatRadius(_radius),
              onChanged: _setRadius,
            ),
            FilledButton(
              onPressed: _save,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(l10n.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
