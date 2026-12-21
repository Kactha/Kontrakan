import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/location_search_service.dart';
import '../theme/app_theme.dart';

/// Full-screen interactive OpenStreetMap location picker with live Indonesian
/// street/area autocomplete (e.g. typing "jl. moh" shows "Jl. Moh Kahfi I", etc.).
class MapLocationPicker extends StatefulWidget {
  final LatLng initialLocation;
  final String? initialQuery;

  const MapLocationPicker({
    super.key,
    required this.initialLocation,
    this.initialQuery,
  });

  static Future<LatLng?> show(
    BuildContext context, {
    required LatLng initialLocation,
    String? initialQuery,
  }) {
    return Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPicker(
          initialLocation: initialLocation,
          initialQuery: initialQuery,
        ),
      ),
    );
  }

  @override
  State<MapLocationPicker> createState() => _MapLocationPickerState();
}

class _MapLocationPickerState extends State<MapLocationPicker> {
  final MapController _mapController = MapController();
  late final TextEditingController _searchCtrl;
  late LatLng _selected;
  double _zoom = 15.0;
  bool _searching = false;
  Timer? _debounce;
  List<LocationSuggestion> _suggestions = const [];
  String? _searchMessage;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialLocation;
    _searchCtrl = TextEditingController(text: widget.initialQuery ?? '');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _mapController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    final q = val.trim();
    if (q.length < 3) {
      setState(() {
        _suggestions = const [];
        _searchMessage = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _searchAddress(q);
    });
  }

  Future<void> _searchAddress([String? overrideQuery]) async {
    final q = (overrideQuery ?? _searchCtrl.text).trim();
    if (q.length < 2) return;
    setState(() {
      _searching = true;
      _searchMessage = null;
    });
    final results = await LocationSearchService.search(q);
    if (!mounted) return;
    setState(() {
      _searching = false;
      _suggestions = results;
      _searchMessage = results.isEmpty
          ? 'Lokasi tidak ditemukan. Coba ketik nama jalan/kecamatan atau tap langsung di peta.'
          : null;
    });
  }

  void _selectSuggestion(LocationSuggestion item) {
    setState(() {
      _selected = item.location;
      _zoom = 16.0;
      _searchCtrl.text = item.fullLabel;
      _suggestions = const [];
      _searchMessage = null;
    });
    _mapController.move(item.location, _zoom);
  }

  void _zoomBy(double delta) {
    final next = (_zoom + delta).clamp(5.0, 18.0);
    setState(() => _zoom = next);
    _mapController.move(_mapController.camera.center, next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Pilih Lokasi Unit di Peta'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text(
              'Gunakan',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            onPressed: () => Navigator.pop(context, _selected),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selected,
              initialZoom: _zoom,
              minZoom: 5.0,
              maxZoom: 18.0,
              onTap: (_, point) {
                setState(() {
                  _selected = point;
                  _suggestions = const [];
                });
              },
              onPositionChanged: (camera, _) {
                _zoom = camera.zoom;
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.sahlu.kontrakan_app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selected,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: AppTheme.primary,
                      size: 44,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Search bar + live autocomplete suggestions overlay
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: _onSearchChanged,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _searchAddress(),
                          style: const TextStyle(fontSize: 13),
                          decoration: const InputDecoration(
                            hintText: 'Ketik nama jalan/kota (mis: jl. moh kahfi)...',
                            prefixIcon: Icon(Icons.search_rounded, size: 18),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: const Size(0, 34),
                          ),
                          onPressed: _searching ? null : () => _searchAddress(),
                          child: _searching
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Cari',
                                  style: TextStyle(fontSize: 12),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_suggestions.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 240),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: AppTheme.border),
                      itemBuilder: (_, i) {
                        final item = _suggestions[i];
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.place_outlined,
                            size: 18,
                            color: AppTheme.primary,
                          ),
                          title: Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: item.subtitle.isNotEmpty
                              ? Text(
                                  item.subtitle,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : null,
                          onTap: () => _selectSuggestion(item),
                        );
                      },
                    ),
                  ),
                ] else if (_searchMessage != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Text(
                      _searchMessage!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Zoom controls
          Positioned(
            right: 12,
            bottom: 136,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'picker_zoom_in',
                  backgroundColor: AppTheme.surface,
                  foregroundColor: AppTheme.textPrimary,
                  onPressed: () => _zoomBy(1),
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 6),
                FloatingActionButton.small(
                  heroTag: 'picker_zoom_out',
                  backgroundColor: AppTheme.surface,
                  foregroundColor: AppTheme.textPrimary,
                  onPressed: () => _zoomBy(-1),
                  child: const Icon(Icons.remove),
                ),
              ],
            ),
          ),

          // Bottom confirm bar
          Positioned(
            left: 12,
            right: 12,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.touch_app_outlined,
                          size: 16,
                          color: AppTheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Tap peta atau pilih hasil pencarian • Lat ${_selected.latitude.toStringAsFixed(5)}, Lng ${_selected.longitude.toStringAsFixed(5)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.location_on_outlined, size: 18),
                        label: const Text('Simpan Titik Lokasi Ini'),
                        onPressed: () => Navigator.pop(context, _selected),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
