import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/kontrakan_model.dart';
import '../data/mock_data.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';
import '../widgets/smart_image.dart';
import 'detail_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const double _defaultZoom = 14.2;

  final MapController _mapController = MapController();
  KontrakanModel? _selectedKontrakan;
  double _currentZoom = _defaultZoom;

  LatLng get _areaCenter =>
      MockData.areaCenters[MockData.selectedArea] ??
      const LatLng(-6.8875, 107.6145);

  List<KontrakanModel> get _visibleUnits => MockData.filteredByAreaKontrakan;

  @override
  void initState() {
    super.initState();
    final units = _visibleUnits;
    _selectedKontrakan = units.isNotEmpty ? units.first : null;
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _selectKontrakan(KontrakanModel k) {
    setState(() => _selectedKontrakan = k);
    _mapController.move(LatLng(k.latitude, k.longitude), _currentZoom);
  }

  void _zoomBy(double delta) {
    final nextZoom = (_currentZoom + delta).clamp(11.0, 18.0);
    setState(() => _currentZoom = nextZoom);
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  void _resetCenter() {
    setState(() => _currentZoom = _defaultZoom);
    _mapController.move(_areaCenter, _defaultZoom);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: MockData.version,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF1F5F9),
          body: SizedBox.expand(
            child: Stack(
              fit: StackFit.expand,
              children: [
            // Interactive OpenStreetMap Canvas (no paid Map API key required)
            _buildOpenStreetMap(),

            // Top Overlay: Radar Status & Legend
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border, width: 1),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                color: AppTheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Lokasi Kontrakan',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Cek lokasi & status unit kosong pada peta interaktif',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.statusGreenBg,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: AppTheme.statusGreenBorder,
                                    width: 1,
                                  ),
                                ),
                                child: const Text(
                                  'LIVE UPDATE',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.statusGreenText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Divider(height: 1, color: AppTheme.border),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _legendItem(
                                AppTheme.statusGreenText,
                                AppTheme.statusGreenBg,
                                'Tersedia',
                              ),
                              _legendItem(
                                AppTheme.statusAmberText,
                                AppTheme.statusAmberBg,
                                'Sedang Survei',
                              ),
                              _legendItem(
                                AppTheme.statusRedText,
                                AppTheme.statusRedBg,
                                'Penuh',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Right-side Zoom & Re-center Controls
            Positioned(
              right: 16,
              top: 152,
              child: Column(
                children: [
                  _mapControlButton(Icons.add, 'Perbesar', () => _zoomBy(1.0)),
                  const SizedBox(height: 6),
                  _mapControlButton(
                    Icons.remove,
                    'Perkecil',
                    () => _zoomBy(-1.0),
                  ),
                  const SizedBox(height: 6),
                  _mapControlButton(
                    Icons.my_location,
                    'Pusat Lokasi',
                    _resetCenter,
                  ),
                ],
              ),
            ),

            // Bottom Preview Card of Selected Kontrakan
            if (_selectedKontrakan != null)
              Positioned(
                bottom: 24,
                left: 16,
                right: 16,
                child: _buildBottomPreviewCard(_selectedKontrakan!),
              ),
          ],
        ),
      ),
    );
      },
    );
  }

  Widget _mapControlButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Material(
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppTheme.border, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 18, color: AppTheme.textPrimary),
          ),
        ),
      ),
    );
  }

  Widget _legendItem(Color fg, Color bg, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpenStreetMap() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _areaCenter,
        initialZoom: _defaultZoom,
        minZoom: 11,
        maxZoom: 18,
        backgroundColor: const Color(0xFFE2E8F0),
        onPositionChanged: (camera, hasGesture) {
          if (hasGesture) {
            _currentZoom = camera.zoom;
          }
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.sahlu.kontrakan_app',
        ),
        MarkerLayer(
          markers: [
            // Pin Locations for Kontrakan in active area using real lat/lng
            ..._visibleUnits.map((k) {
              return Marker(
                point: LatLng(k.latitude, k.longitude),
                width: 84,
                height: 58,
                alignment: Alignment.topCenter,
                child: _buildMapPin(kontrakan: k),
              );
            }),
          ],
        ),
        SimpleAttributionLayer.singleLink(
          text: '© OpenStreetMap contributors',
          alignment: Alignment.bottomRight,
          textStyle: const TextStyle(
            fontSize: 10,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildMapPin({required KontrakanModel kontrakan}) {
    final isSelected = _selectedKontrakan?.id == kontrakan.id;

    Color pinColor;
    switch (kontrakan.status) {
      case UnitStatus.tersedia:
        pinColor = AppTheme.statusGreenText;
        break;
      case UnitStatus.sedangDisurvei:
        pinColor = AppTheme.statusAmberText;
        break;
      case UnitStatus.penuh:
        pinColor = AppTheme.statusRedText;
        break;
    }

    return GestureDetector(
      onTap: () => _selectKontrakan(kontrakan),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primary : AppTheme.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isSelected ? AppTheme.primaryDark : AppTheme.border,
                width: 1,
              ),
            ),
            child: Text(
              '${(kontrakan.monthlyPrice / 1000).toStringAsFixed(0)}rb',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppTheme.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: pinColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPreviewCard(KontrakanModel k) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SmartImage(
                  source: k.imageUrls.isNotEmpty ? k.imageUrls.first : '',
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StatusBadge(status: k.status, isCompact: true),
                        Text(
                          k.distanceToCampus.split('(').first.trim(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      k.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      k.gangName,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: AppTheme.formatRupiah(k.monthlyPrice),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                          const TextSpan(
                            text: ' / bln',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8),
                minimumSize: const Size(0, 36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DetailScreen(kontrakan: k),
                  ),
                ).then((_) => setState(() {}));
              },
              child: const Text(
                'Lihat Detail & Biaya',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
