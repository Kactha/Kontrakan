import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config/supabase_config.dart';
import '../models/auth_session.dart';
import '../models/kontrakan_model.dart';
import '../data/mock_data.dart';
import '../services/location_search_service.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/map_location_picker.dart';
import '../widgets/smart_image.dart';
import '../widgets/status_badge.dart';
import 'chat_list_screen.dart';
import 'owner_profile_screen.dart';
import 'owner_settings_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  final UserSession session;
  final VoidCallback onLogout;
  final int initialTab;

  const OwnerDashboardScreen({
    super.key,
    required this.session,
    required this.onLogout,
    this.initialTab = 0,
  });

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  late int _currentTab; // 0: Unit & Survei, 1: Chat, 2: Profil, 3: Pengaturan
  late UserSession _session;
  String _selectedPropertyId = '';

  List<KontrakanModel> get _ownerUnits => MockData.unitsForOwner(_session);

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab.clamp(0, 3);
    _session = widget.session;
    final units = _ownerUnits;
    if (units.isNotEmpty) {
      _selectedPropertyId = units.first.id;
    }
    MockData.syncKontrakanFromSupabase();
  }

  KontrakanModel? get _selectedProperty {
    final units = _ownerUnits;
    if (units.isEmpty) return null;
    final idx = units.indexWhere((k) => k.id == _selectedPropertyId);
    return idx != -1 ? units[idx] : units.first;
  }

  Future<void> _confirmDeleteUnit(KontrakanModel prop) async {
    if (prop.ownerId != _session.id) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Hapus Unit Kontrakan?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Unit "${prop.title}" akan dihapus dari daftar penjual dan halaman pembeli.',
          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.statusRedText,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    MockData.kontrakanList.removeWhere((k) => k.id == prop.id);
    final remaining = _ownerUnits;
    if (_selectedPropertyId == prop.id) {
      _selectedPropertyId = remaining.isNotEmpty ? remaining.first.id : '';
    }
    MockData.notifyChanged();
    if (SupabaseConfig.isConfigured) {
      await SupabaseService.deleteKontrakan(prop.id);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Unit "${prop.title}" berhasil dihapus.')),
    );
  }

  @override
  void didUpdateWidget(covariant OwnerDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session.id != widget.session.id) {
      _session = widget.session;
      final units = _ownerUnits;
      _selectedPropertyId = units.isNotEmpty ? units.first.id : '';
    }
  }

  void _updateSurveyStatus(
    SurveyBookingModel survey,
    String newStatus, {
    String? pin,
  }) {
    final idx = MockData.mySurveys.indexWhere((s) => s.id == survey.id);
    if (idx != -1) {
      MockData.mySurveys[idx] = survey.copyWith(
        status: newStatus,
        keyboxPin: pin,
      );
      MockData.notifyChanged();
    }
  }

  void _showPinDialog(SurveyBookingModel survey) {
    final pinCtrl = TextEditingController(
      text: survey.keyboxPin ?? MockData.ownerSettings.defaultKeyboxPin,
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Kirim PIN Kotak Kunci',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kirim kode akses untuk ${survey.buyerName} pada survei "${survey.kontrakanTitle}":',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              decoration: const InputDecoration(
                labelText: 'Kode PIN Keybox',
                hintText: 'Contoh: PIN-8821',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final pin = pinCtrl.text.trim();
              if (pin.isEmpty) return;
              _updateSurveyStatus(survey, 'Disetujui Pemilik', pin: pin);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('PIN "$pin" dikirim ke ${survey.buyerName}'),
                ),
              );
            },
            child: const Text('Kirim PIN'),
          ),
        ],
      ),
    );
  }

  void _showPropertyFormDialog({KontrakanModel? existing}) {
    if (existing != null && existing.ownerId != _session.id) return;
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final gangCtrl = TextEditingController(text: existing?.gangName ?? '');
    final distanceCtrl = TextEditingController(
      text: existing?.distanceToCampus ?? '400 meter (5 menit jalan kaki)',
    );
    final priceCtrl = TextEditingController(
      text: existing != null ? '${existing.monthlyPrice}' : '950000',
    );
    final descCtrl = TextEditingController(
      text:
          existing?.description ??
          'Kontrakan bersih, air lancar, lingkungan tenang dan aman.',
    );
    final facilitiesCtrl = TextEditingController(
      text: existing != null
          ? existing.facilities.join(', ')
          : 'Kamar Mandi Dalam, Parkir Motor, Token Listrik Mandiri',
    );
    final imageUrlCtrl = TextEditingController();
    final areaCtrl = TextEditingController(
      text: existing?.cityArea ?? (_session.cityArea ?? ''),
    );
    LatLng selectedLocation = existing != null
        ? LatLng(existing.latitude, existing.longitude)
        : const LatLng(-6.2088, 106.8456);
    final miniMapController = MapController();
    List<LocationSuggestion> areaSuggestions = const [];
    bool isSearchingArea = false;
    Timer? areaDebounce;

    PetakType selectedType = existing?.petakType ?? PetakType.tigaSekat;
    bool canMonthly = existing?.canMonthly ?? true;
    bool canSplitBill = existing?.canSplitBill ?? true;
    bool isCarAccessible = existing?.isCarAccessible ?? false;
    final List<String> imageUrls = existing != null
        ? List<String>.from(existing.imageUrls)
        : <String>[];
    bool isUploadingImage = false;
    bool isSaving = false;
    String? imageError;
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> handleUploadImage() async {
              setModalState(() {
                isUploadingImage = true;
                imageError = null;
              });
              try {
                final picked = await pickImageBytes();
                if (picked == null) return;

                String url;
                bool uploadedToCloud = false;
                if (SupabaseConfig.isConfigured &&
                    SupabaseConfig.accessToken != null) {
                  final uploaded = await SupabaseService.uploadImage(
                    bytes: picked.bytes,
                    fileName: picked.name,
                    mimeType: picked.mimeType,
                    folder: 'units',
                  );
                  if (uploaded != null) {
                    url = uploaded;
                    uploadedToCloud = true;
                  } else {
                    url = picked.toDataUrl();
                  }
                } else {
                  url = picked.toDataUrl();
                }

                setModalState(() {
                  imageUrls.insert(0, url);
                  imageError = null;
                });
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text(
                        uploadedToCloud
                            ? 'Foto "${picked.name}" diunggah ke Supabase Storage!'
                            : 'Foto "${picked.name}" berhasil ditambahkan.',
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Gagal mengunggah gambar: $e')),
                  );
                }
              } finally {
                if (ctx.mounted) {
                  setModalState(() => isUploadingImage = false);
                }
              }
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 14,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(ctx).size.height * 0.88,
                  ),
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppTheme.border,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            isEdit
                                ? 'Edit Data Unit Kontrakan'
                                : 'Tambah Unit Kontrakan Baru',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Upload Gambar Section
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Foto Unit Kontrakan',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              Text(
                                '${imageUrls.length} foto • Tap foto untuk jadi utama',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (imageUrls.isEmpty)
                            InkWell(
                              onTap: isUploadingImage
                                  ? null
                                  : handleUploadImage,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: imageError != null
                                        ? AppTheme.statusRedText
                                        : AppTheme.primaryBorder,
                                    width: 1.2,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.add_a_photo_outlined,
                                      size: 26,
                                      color: imageError != null
                                          ? AppTheme.statusRedText
                                          : AppTheme.primary,
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Klik untuk Upload Foto Unit dari Perangkat',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Format JPG, PNG, WebP (otomatis dikompres agar cepat tampil)',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.textSecondary,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 86,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: imageUrls.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (_, i) {
                                  return GestureDetector(
                                    onTap: () {
                                      if (i == 0) return;
                                      setModalState(() {
                                        final picked = imageUrls.removeAt(i);
                                        imageUrls.insert(0, picked);
                                      });
                                    },
                                    child: Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: SmartImage(
                                            source: imageUrls[i],
                                            width: 108,
                                            height: 86,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        if (i == 0)
                                          Positioned(
                                            bottom: 4,
                                            left: 4,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.primary,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: const Text(
                                                'Foto Utama',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                        Positioned(
                                          top: 4,
                                          right: 4,
                                          child: InkWell(
                                            onTap: () {
                                              setModalState(() {
                                                imageUrls.removeAt(i);
                                              });
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: const BoxDecoration(
                                                color: Colors.black54,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.close,
                                                size: 13,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          if (imageError != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              imageError!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.statusRedText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              icon: isUploadingImage
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.upload_file_outlined,
                                      size: 17,
                                    ),
                              label: Text(
                                isUploadingImage
                                    ? 'Mengunggah Gambar...'
                                    : imageUrls.isEmpty
                                    ? 'Pilih Foto dari Perangkat'
                                    : 'Tambah Foto Lagi dari Perangkat',
                                style: const TextStyle(fontSize: 12),
                              ),
                              onPressed: isUploadingImage
                                  ? null
                                  : handleUploadImage,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: imageUrlCtrl,
                                  style: const TextStyle(fontSize: 12),
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Atau tempel URL foto (https://...)',
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Tambah URL Foto',
                                icon: const Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: AppTheme.primary,
                                ),
                                onPressed: () {
                                  final u = imageUrlCtrl.text.trim();
                                  if (u.startsWith('http://') ||
                                      u.startsWith('https://')) {
                                    setModalState(() {
                                      imageUrls.insert(0, u);
                                      imageUrlCtrl.clear();
                                      imageError = null;
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: titleCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Nama Unit Kontrakan',
                              hintText: 'Misal: Kontrakan Melati 3 Sekat',
                            ),
                            validator: (v) => (v?.trim().isEmpty ?? true)
                                ? 'Wajib diisi'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: areaCtrl,
                            decoration: InputDecoration(
                              labelText: 'Wilayah / Nama Jalan',
                              hintText: 'Ketik mis: jl. moh kahfi, depok, dago...',
                              suffixIcon: isSearchingArea
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : areaCtrl.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 16),
                                      onPressed: () {
                                        areaDebounce?.cancel();
                                        setModalState(() {
                                          areaCtrl.clear();
                                          areaSuggestions = const [];
                                          isSearchingArea = false;
                                        });
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (val) {
                              areaDebounce?.cancel();
                              final q = val.trim();
                              if (q.length < 3) {
                                setModalState(() {
                                  areaSuggestions = const [];
                                  isSearchingArea = false;
                                });
                                return;
                              }
                              setModalState(() => isSearchingArea = true);
                              areaDebounce = Timer(
                                const Duration(milliseconds: 350),
                                () async {
                                  final results =
                                      await LocationSearchService.search(q);
                                  if (!ctx.mounted) return;
                                  setModalState(() {
                                    isSearchingArea = false;
                                    areaSuggestions = results;
                                  });
                                },
                              );
                            },
                            validator: (v) => (v?.trim().isEmpty ?? true)
                                ? 'Wilayah wajib diisi'
                                : null,
                          ),
                          if (areaSuggestions.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              constraints: const BoxConstraints(maxHeight: 180),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.primaryBorder),
                              ),
                              child: ListView.separated(
                                shrinkWrap: true,
                                padding: const EdgeInsets.symmetric(vertical: 2),
                                itemCount: areaSuggestions.length,
                                separatorBuilder: (_, _) => const Divider(
                                  height: 1,
                                  color: AppTheme.border,
                                ),
                                itemBuilder: (_, i) {
                                  final item = areaSuggestions[i];
                                  return ListTile(
                                    dense: true,
                                    visualDensity: VisualDensity.compact,
                                    leading: const Icon(
                                      Icons.place_outlined,
                                      size: 16,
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
                                              fontSize: 10,
                                              color: AppTheme.textSecondary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          )
                                        : null,
                                    onTap: () {
                                      areaDebounce?.cancel();
                                      setModalState(() {
                                        areaCtrl.text = item.fullLabel;
                                        selectedLocation = item.location;
                                        areaSuggestions = const [];
                                        isSearchingArea = false;
                                      });
                                      miniMapController.move(
                                        item.location,
                                        15.5,
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),

                          // Pemilihan Lokasi di Peta (Interactive Map Picker)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Titik Lokasi di Peta',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(
                                  Icons.open_in_full_rounded,
                                  size: 14,
                                ),
                                label: const Text(
                                  'Pilih di Peta',
                                  style: TextStyle(fontSize: 11),
                                ),
                                onPressed: () async {
                                  final picked = await MapLocationPicker.show(
                                    ctx,
                                    initialLocation: selectedLocation,
                                    initialQuery: areaCtrl.text.trim().isNotEmpty
                                        ? areaCtrl.text.trim()
                                        : addressCtrl.text.trim(),
                                  );
                                  if (picked != null && ctx.mounted) {
                                    setModalState(() {
                                      selectedLocation = picked;
                                    });
                                    miniMapController.move(picked, 15.0);
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 150,
                              decoration: BoxDecoration(
                                border: Border.all(color: AppTheme.border),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: FlutterMap(
                                mapController: miniMapController,
                                options: MapOptions(
                                  initialCenter: selectedLocation,
                                  initialZoom: 14.5,
                                  onTap: (_, point) {
                                    setModalState(() {
                                      selectedLocation = point;
                                    });
                                  },
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate:
                                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                    userAgentPackageName:
                                        'com.sahlu.kontrakan_app',
                                  ),
                                  MarkerLayer(
                                    markers: [
                                      Marker(
                                        point: selectedLocation,
                                        width: 40,
                                        height: 40,
                                        alignment: Alignment.topCenter,
                                        child: const Icon(
                                          Icons.location_on_rounded,
                                          color: AppTheme.primary,
                                          size: 38,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap peta atau klik "Pilih di Peta" untuk cari alamat • ${selectedLocation.latitude.toStringAsFixed(5)}, ${selectedLocation.longitude.toStringAsFixed(5)}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: addressCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Alamat Lengkap',
                              hintText: 'Jl. Tubagus Ismail No. 20',
                            ),
                            validator: (v) => (v?.trim().isEmpty ?? true)
                                ? 'Wajib diisi'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: gangCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Patokan / Nama Jalan',
                              hintText: 'Jalan Mawar (Akses Motor Lega)',
                            ),
                            validator: (v) => (v?.trim().isEmpty ?? true)
                                ? 'Wajib diisi'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: priceCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Harga / Bulan (Rp)',
                                  ),
                                  validator: (v) {
                                    final parsed = int.tryParse(v ?? '');
                                    if (parsed == null || parsed <= 0) {
                                      return 'Nominal valid';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<PetakType>(
                                  initialValue: selectedType,
                                  decoration: const InputDecoration(
                                    labelText: 'Tipe Petak',
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: PetakType.tigaSekat,
                                      child: Text(
                                        '3 Sekat',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: PetakType.duaSekat,
                                      child: Text(
                                        '2 Sekat',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: PetakType.paviliun,
                                      child: Text(
                                        'Paviliun',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: PetakType.kamarMandiLuar,
                                      child: Text(
                                        'KM Luar',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      setModalState(() => selectedType = v);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: distanceCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Estimasi Jarak',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: descCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Deskripsi Singkat',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: facilitiesCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Fasilitas (pisahkan dengan koma)',
                              hintText: 'Wi-Fi, AC, Parkir Motor, KM Dalam',
                            ),
                          ),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Bisa Bayar Bulanan',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: canMonthly,
                            onChanged: (v) =>
                                setModalState(() => canMonthly = v ?? true),
                          ),
                          CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Bisa Patungan (Split Bill)',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: canSplitBill,
                            onChanged: (v) =>
                                setModalState(() => canSplitBill = v ?? true),
                          ),
                          CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Akses Masuk Mobil',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: isCarAccessible,
                            onChanged: (v) => setModalState(
                              () => isCarAccessible = v ?? false,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isSaving || isUploadingImage
                                  ? null
                                  : () async {
                                      if (imageUrls.isEmpty) {
                                        setModalState(() {
                                          imageError =
                                              'Upload minimal 1 foto unit atau tempel URL foto terlebih dahulu.';
                                        });
                                        return;
                                      }
                                      if (!(formKey.currentState?.validate() ??
                                          false)) {
                                        return;
                                      }
                                      setModalState(() => isSaving = true);
                                      final price = int.parse(
                                        priceCtrl.text.trim(),
                                      );
                                      final chosenArea = areaCtrl.text.trim();
                                      final parsedFacilities = facilitiesCtrl
                                          .text
                                          .split(',')
                                          .map((e) => e.trim())
                                          .where((e) => e.isNotEmpty)
                                          .toList();
                                      final finalFacilities =
                                          parsedFacilities.isNotEmpty
                                          ? parsedFacilities
                                          : [
                                              if (canMonthly)
                                                'Bisa Sewa Bulanan',
                                              if (canSplitBill)
                                                'Bisa Patungan',
                                              if (isCarAccessible)
                                                'Akses Masuk Mobil',
                                              'Kamar Mandi Dalam',
                                            ];

                                      KontrakanModel saved;
                                      if (isEdit) {
                                        saved = existing.copyWith(
                                          ownerId: _session.id,
                                          title: titleCtrl.text.trim(),
                                          cityArea: chosenArea,
                                          address: addressCtrl.text.trim(),
                                          gangName: gangCtrl.text.trim(),
                                          distanceToCampus: distanceCtrl.text
                                              .trim(),
                                          monthlyPrice: price,
                                          petakType: selectedType,
                                          canMonthly: canMonthly,
                                          canSplitBill: canSplitBill,
                                          isCarAccessible: isCarAccessible,
                                          description: descCtrl.text.trim(),
                                          imageUrls: List<String>.from(
                                            imageUrls,
                                          ),
                                          facilities: finalFacilities,
                                          latitude: selectedLocation.latitude,
                                          longitude: selectedLocation.longitude,
                                        );
                                        final idx = MockData.kontrakanList
                                            .indexWhere(
                                              (k) => k.id == existing.id,
                                            );
                                        if (idx != -1) {
                                          MockData.kontrakanList[idx] = saved;
                                        }
                                      } else {
                                        saved = KontrakanModel(
                                          id: 'k-${DateTime.now().millisecondsSinceEpoch}',
                                          ownerId: _session.id,
                                          title: titleCtrl.text.trim(),
                                          ownerName: _session.name,
                                          ownerPhone: _session.phone,
                                          cityArea: chosenArea,
                                          address: addressCtrl.text.trim(),
                                          gangName: gangCtrl.text.trim(),
                                          distanceToCampus: distanceCtrl.text
                                              .trim(),
                                          monthlyPrice: price,
                                          status: UnitStatus.tersedia,
                                          statusNote:
                                              'Unit Baru Ditambahkan Pemilik',
                                          petakType: selectedType,
                                          electricityWatt: 1300,
                                          waterSource:
                                              'Air Bersih Lancar 24 Jam',
                                          isCarAccessible: isCarAccessible,
                                          canMonthly: canMonthly,
                                          canSplitBill: canSplitBill,
                                          rating: 5.0,
                                          reviewCount: 0,
                                          imageUrls: List<String>.from(
                                            imageUrls,
                                          ),
                                          facilities: finalFacilities,
                                          description: descCtrl.text.trim(),
                                          latitude: selectedLocation.latitude,
                                          longitude: selectedLocation.longitude,
                                          checkInInstruction:
                                              'Hubungi ${_session.name} (${_session.phone}) sebelum check-in.',
                                          reviews: const [],
                                        );
                                        MockData.kontrakanList.insert(0, saved);
                                        _selectedPropertyId = saved.id;
                                      }
                                      MockData.notifyChanged();

                                      String? cloudErr;
                                      bool syncedCloud = false;
                                      if (SupabaseConfig.isConfigured &&
                                          SupabaseConfig.accessToken != null) {
                                        cloudErr = await SupabaseService
                                            .upsertKontrakan(saved);
                                        syncedCloud = cloudErr == null;
                                      }

                                      if (ctx.mounted) {
                                        Navigator.pop(ctx);
                                      }
                                      if (mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              cloudErr != null
                                                  ? 'Unit tersimpan lokal, tetapi sinkronisasi Supabase gagal: $cloudErr'
                                                  : isEdit
                                                  ? 'Data & foto unit berhasil diperbarui${syncedCloud ? ' ke Supabase' : ''}!'
                                                  : 'Unit & foto berhasil diunggah${syncedCloud ? ' ke Supabase' : ''} dan langsung tampil di halaman Pembeli!',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                              child: isSaving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      isEdit
                                          ? 'Simpan Perubahan'
                                          : 'Upload & Tampilkan ke Pembeli',
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    switch (_currentTab) {
      case 1:
        body = ChatListScreen(session: _session);
        break;
      case 2:
        body = OwnerProfileScreen(
          session: _session,
          onSessionUpdated: (updated) {
            setState(() => _session = updated);
          },
        );
        break;
      case 3:
        body = OwnerSettingsScreen(
          session: _session,
          onLogout: widget.onLogout,
        );
        break;
      default:
        body = _buildDashboardTab();
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: ValueListenableBuilder<int>(
        valueListenable: MockData.version,
        builder: (context, _, _) {
          final unreadChats = MockData.totalUnreadChatsFor(UserRole.owner);
          return Container(
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(top: BorderSide(color: AppTheme.border, width: 1)),
            ),
            child: SafeArea(
              child: BottomNavigationBar(
                currentIndex: _currentTab,
                onTap: (idx) => setState(() => _currentTab = idx),
                type: BottomNavigationBarType.fixed,
                backgroundColor: AppTheme.surface,
                selectedItemColor: AppTheme.primary,
                unselectedItemColor: AppTheme.textSecondary,
                selectedFontSize: 11,
                unselectedFontSize: 11,
                selectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w400,
                ),
                elevation: 0,
                items: [
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.dashboard_outlined),
                    activeIcon: Icon(Icons.dashboard),
                    label: 'Dashboard',
                  ),
                  BottomNavigationBarItem(
                    icon: unreadChats > 0
                        ? Badge(
                            label: Text('$unreadChats'),
                            backgroundColor: AppTheme.primary,
                            textColor: Colors.white,
                            child: const Icon(Icons.chat_outlined),
                          )
                        : const Icon(Icons.chat_outlined),
                    activeIcon: unreadChats > 0
                        ? Badge(
                            label: Text('$unreadChats'),
                            backgroundColor: AppTheme.primary,
                            textColor: Colors.white,
                            child: const Icon(Icons.chat),
                          )
                        : const Icon(Icons.chat),
                    label: 'Chat',
                  ),
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.person_outline),
                    activeIcon: Icon(Icons.person),
                    label: 'Profil',
                  ),
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.settings_outlined),
                    activeIcon: Icon(Icons.settings),
                    label: 'Pengaturan',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDashboardTab() {
    return ValueListenableBuilder<int>(
      valueListenable: MockData.version,
      builder: (context, _, _) {
        final ownerUnits = _ownerUnits;
        final selected = _selectedProperty;
        final totalUnits = ownerUnits.length;
        final availableCount = ownerUnits
            .where((k) => k.status == UnitStatus.tersedia)
            .length;
        final busyCount = totalUnits - availableCount;
        final surveys = MockData.surveysForOwner(_session);

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('Dashboard Pemilik'),
            actions: [
              TextButton.icon(
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Keluar', style: TextStyle(fontSize: 12)),
                onPressed: widget.onLogout,
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Welcome Owner Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipOval(
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child:
                                  (_session.avatarUrl != null &&
                                      _session.avatarUrl!.isNotEmpty)
                                  ? SmartImage(
                                      source: _session.avatarUrl!,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      color: AppTheme.primarySubtle,
                                      child: const Icon(
                                        Icons.person_outline,
                                        color: AppTheme.primary,
                                        size: 22,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _session.name,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _session.propertySummary ??
                                      'Sesi Pemilik • ${_session.email}',
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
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
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.verified,
                                  color: AppTheme.statusGreenText,
                                  size: 12,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Terverifikasi',
                                  style: TextStyle(
                                    color: AppTheme.statusGreenText,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: AppTheme.border, height: 1),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _ownerStatItem('Total Unit', '$totalUnits Unit'),
                          const SizedBox(width: 8),
                          _ownerStatItem('Tersedia', '$availableCount Unit'),
                          const SizedBox(width: 8),
                          _ownerStatItem('Survei/Penuh', '$busyCount Unit'),
                          const SizedBox(width: 8),
                          _ownerStatItem('Survei Masuk', '${surveys.length}'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Header Kelola Unit + Tambah Unit
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Upload & Kelola Unit',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Unit & foto yang diunggah langsung tampil di halaman Pembeli.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add_photo_alternate_outlined, size: 16),
                      label: const Text(
                        'Upload Unit',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 36),
                      ),
                      onPressed: () => _showPropertyFormDialog(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Daftar Unit Milik Akun Ini (dengan Foto, Edit, Hapus, & Status)
                Builder(
                  builder: (context) {
                    final visibleUnits = ownerUnits;

                    if (visibleUnits.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: AppTheme.cardDecoration,
                        child: Column(
                          children: [
                            const Icon(
                              Icons.add_home_work_outlined,
                              size: 36,
                              color: AppTheme.textMuted,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Belum ada unit yang Anda unggah',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tekan tombol Upload Unit di atas untuk menambahkan produk kontrakan beserta fotonya.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.upload_outlined, size: 16),
                              label: const Text(
                                'Upload Unit Pertama',
                                style: TextStyle(fontSize: 12),
                              ),
                              onPressed: () => _showPropertyFormDialog(),
                            ),
                          ],
                        ),
                      );
                    }

                    final activeUnit = visibleUnits.any(
                      (k) => k.id == selected?.id,
                    )
                        ? selected!
                        : visibleUnits.first;

                    return Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: AppTheme.cardDecoration,
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              value: activeUnit.id,
                              items: visibleUnits
                                  .map(
                                    (k) => DropdownMenuItem(
                                      value: k.id,
                                      child: Text(
                                        '${k.title} (${AppTheme.formatRupiah(k.monthlyPrice)})',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedPropertyId = val);
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: AppTheme.cardDecoration,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: SmartImage(
                                          source: activeUnit.imageUrls.isNotEmpty
                                              ? activeUnit.imageUrls.first
                                              : '',
                                          width: 56,
                                          height: 56,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 2,
                                        right: 2,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black87,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            '${activeUnit.imageUrls.length} foto',
                                            style: const TextStyle(
                                              fontSize: 9,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          activeUnit.title,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${activeUnit.cityArea} • ${AppTheme.formatRupiah(activeUnit.monthlyPrice)}/bln',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textSecondary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        StatusBadge(
                                          status: activeUnit.status,
                                          isCompact: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit Unit & Upload Foto',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      color: AppTheme.primary,
                                      size: 20,
                                    ),
                                    onPressed: () => _showPropertyFormDialog(
                                      existing: activeUnit,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus Unit',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: AppTheme.statusRedText,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _confirmDeleteUnit(activeUnit),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),

                // Dynamic Permintaan Survei Masuk
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Permintaan Survei Masuk',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primarySubtle,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppTheme.primaryBorder,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '${surveys.length} Permintaan',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (surveys.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.cardDecoration,
                    child: const Text(
                      'Belum ada jadwal survei masuk dari calon pembeli.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...surveys.map((survey) => _buildSurveyRequestCard(survey)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSurveyRequestCard(SurveyBookingModel survey) {
    final initials = survey.buyerName
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();
    final isApproved = survey.status.toLowerCase().contains('disetujui');
    final isRejected = survey.status.toLowerCase().contains('ditolak');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppTheme.primary,
                child: Text(
                  initials.isEmpty ? 'CP' : initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${survey.buyerName} • ${survey.kontrakanTitle}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      survey.notes,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isRejected
                      ? AppTheme.statusRedBg
                      : isApproved
                      ? AppTheme.statusGreenBg
                      : AppTheme.statusAmberBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isRejected
                        ? AppTheme.statusRedBorder
                        : isApproved
                        ? AppTheme.statusGreenBorder
                        : AppTheme.statusAmberBorder,
                  ),
                ),
                child: Text(
                  survey.status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isRejected
                        ? AppTheme.statusRedText
                        : isApproved
                        ? AppTheme.statusGreenText
                        : AppTheme.statusAmberText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.border, width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 14,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${AppTheme.formatDate(survey.surveyDate)}, ${survey.timeSlot} (${survey.surveyType})',
                    style: const TextStyle(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (survey.keyboxPin != null) ...[
            const SizedBox(height: 8),
            Text(
              'PIN Keybox Terkirim: ${survey.keyboxPin}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryDark,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    minimumSize: const Size(0, 36),
                  ),
                  onPressed: () => _showPinDialog(survey),
                  child: const Text(
                    'Kirim PIN Kunci',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    minimumSize: const Size(0, 36),
                  ),
                  onPressed: isApproved
                      ? null
                      : () {
                          _updateSurveyStatus(survey, 'Disetujui Pemilik');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Jadwal survei ${survey.buyerName} disetujui',
                              ),
                            ),
                          );
                        },
                  child: Text(
                    isApproved ? 'Sudah Disetujui' : 'Setujui Survei',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ownerStatItem(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.border, width: 1),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 10,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
