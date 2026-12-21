import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data/mock_data.dart';
import '../models/kontrakan_model.dart';
import '../services/midtrans_service.dart';
import '../theme/app_theme.dart';
import '../utils/receipt_pdf_generator.dart';
import '../utils/web_actions.dart';
import '../widgets/midtrans_checkout_dialog.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  int _activeTab = 0; // 0: Jadwal Survei, 1: Unit Di-Hold (Booking)
  String? _downloadingHoldId;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _activeTab == 1 && MockData.myHolds.isNotEmpty) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: MockData.version,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('Jadwal & Booking Saya'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    _buildTabButton(
                      0,
                      'Jadwal Survei (${MockData.mySurveys.length})',
                    ),
                    _buildTabButton(
                      1,
                      'Unit Di-Hold (${MockData.myHolds.length})',
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            child: _activeTab == 0 ? _buildSurveysList() : _buildHoldsList(),
          ),
        );
      },
    );
  }

  Widget _buildTabButton(int index, String title) {
    final isSelected = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isSelected
                ? Border.all(color: AppTheme.border, width: 1)
                : null,
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? AppTheme.textPrimary : AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildSurveysList() {
    if (MockData.mySurveys.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Icon(
                Icons.event_busy_outlined,
                size: 48,
                color: AppTheme.textMuted,
              ),
              const SizedBox(height: 12),
              const Text(
                'Belum Ada Jadwal Survei',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Cari kontrakan di Beranda lalu klik "Jadwal Survei" untuk melihat unit langsung secara gratis!',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: MockData.mySurveys.map((survey) {
        final dateStr = AppTheme.formatDateFull(survey.surveyDate);
        final isApproved = survey.status.toLowerCase().contains('disetujui');
        final isRejected = survey.status.toLowerCase().contains('ditolak');
        final badgeBg = isRejected
            ? AppTheme.statusRedBg
            : isApproved
            ? AppTheme.statusGreenBg
            : AppTheme.statusAmberBg;
        final badgeBorder = isRejected
            ? AppTheme.statusRedBorder
            : isApproved
            ? AppTheme.statusGreenBorder
            : AppTheme.statusAmberBorder;
        final badgeText = isRejected
            ? AppTheme.statusRedText
            : isApproved
            ? AppTheme.statusGreenText
            : AppTheme.statusAmberText;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: badgeBorder, width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isRejected
                              ? Icons.cancel_outlined
                              : isApproved
                              ? Icons.check_circle
                              : Icons.hourglass_top_rounded,
                          size: 12,
                          color: badgeText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          survey.status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: badgeText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    survey.id,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                survey.kontrakanTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 14,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      survey.gangName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.border, width: 1),
                ),
                child: Column(
                  children: [
                    _infoRow(
                      Icons.calendar_today_outlined,
                      'Waktu Survei',
                      '$dateStr (${survey.timeSlot})',
                    ),
                    const SizedBox(height: 6),
                    _infoRow(
                      Icons.meeting_room_outlined,
                      'Metode',
                      survey.surveyType,
                    ),
                    const SizedBox(height: 6),
                    _infoRow(Icons.notes_outlined, 'Catatan', survey.notes),
                    if (survey.keyboxPin != null) ...[
                      const SizedBox(height: 6),
                      _infoRow(
                        Icons.key_outlined,
                        'PIN Keybox',
                        survey.keyboxPin!,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.chat_outlined, size: 14),
                      label: const Text(
                        'Chat ke WA',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        minimumSize: const Size(0, 36),
                      ),
                      onPressed: () => _openWhatsAppOwner(survey),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.directions_outlined, size: 14),
                      label: const Text(
                        'Petunjuk Jalan',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        minimumSize: const Size(0, 36),
                      ),
                      onPressed: () => _showDirectionsSheet(survey),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      icon: const Icon(Icons.edit_calendar_outlined, size: 14),
                      label: const Text(
                        'Ubah Jadwal',
                        style: TextStyle(fontSize: 11),
                      ),
                      onPressed: () => _showRescheduleDialog(survey),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      icon: const Icon(
                        Icons.cancel_outlined,
                        size: 14,
                        color: AppTheme.statusRedText,
                      ),
                      label: const Text(
                        'Batalkan',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.statusRedText,
                        ),
                      ),
                      onPressed: () => _confirmCancelSurvey(survey),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHoldsList() {
    if (MockData.myHolds.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Icon(
                Icons.lock_open_outlined,
                size: 48,
                color: AppTheme.textMuted,
              ),
              const SizedBox(height: 12),
              const Text(
                'Belum Ada Unit yang Ditahan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Gunakan fitur "Tahan Unit 24 Jam" agar kontrakan incaran Anda tidak diserobot calon penyewa lain!',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: MockData.myHolds.map((hold) {
        final remainingDuration = hold.holdExpiresAt.difference(DateTime.now());
        final countdownText = hold.isFullyPaid
            ? 'Unit Resmi Dimiliki (Lunas)'
            : _formatCountdown(remainingDuration);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: hold.isFullyPaid
                            ? AppTheme.statusGreenBg
                            : AppTheme.statusAmberBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: hold.isFullyPaid
                              ? AppTheme.statusGreenBorder
                              : AppTheme.statusAmberBorder,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            hold.isFullyPaid
                                ? Icons.verified_outlined
                                : Icons.timer_outlined,
                            size: 12,
                            color: hold.isFullyPaid
                                ? AppTheme.statusGreenText
                                : AppTheme.statusAmberText,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              countdownText,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: hold.isFullyPaid
                                    ? AppTheme.statusGreenText
                                    : AppTheme.statusAmberText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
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
                    child: Text(
                      hold.isFullyPaid ? 'Lunas Penuh' : 'DP Terverifikasi',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.statusGreenText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                hold.kontrakanTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Durasi Sewa: ${hold.durationMonths} Bulan ${hold.isSplitBill ? "(Patungan ${hold.splitWithCount} Orang)" : ""}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 12),

              // Keybox Code Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primarySubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primaryBorder, width: 1),
                ),
                child: Column(
                  children: [
                    const Text(
                      'PIN KODE AKSES KEYBOX DIGITAL:',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hold.selfCheckInCode,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryDark,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Gunakan kode ini pada kotak gembok di samping pintu kontrakan',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Rincian Pembayaran
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.border, width: 1),
                ),
                child: Column(
                  children: [
                    _infoRow(
                      Icons.receipt_outlined,
                      'DP Pengunci Unit',
                      AppTheme.formatRupiah(hold.dpAmount),
                    ),
                    const SizedBox(height: 6),
                    _infoRow(
                      Icons.payments_outlined,
                      'Sisa Pelunasan',
                      AppTheme.formatRupiah(hold.totalAmount - hold.dpAmount),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (!hold.isFullyPaid) ...[
                ElevatedButton.icon(
                  icon: const Icon(Icons.payments_outlined, size: 16),
                  label: Text(
                    'Lunasi Sekarang (${AppTheme.formatRupiah(hold.totalAmount - hold.dpAmount)})',
                    style: const TextStyle(fontSize: 12),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 40),
                  ),
                  onPressed: () => _showSettlePaymentDialog(hold),
                ),
                const SizedBox(height: 8),
              ],

              OutlinedButton.icon(
                icon: _downloadingHoldId == hold.id
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.file_download_outlined, size: 16),
                label: Text(
                  _downloadingHoldId == hold.id
                      ? 'Menyiapkan Kwitansi PDF...'
                      : 'Unduh Kwitansi Digital (PDF)',
                  style: const TextStyle(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 38),
                ),
                onPressed: _downloadingHoldId == hold.id
                    ? null
                    : () => _downloadReceipt(hold),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _infoRow(IconData icon, String label, String val) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppTheme.primary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        Expanded(
          child: Text(
            val,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
        ),
      ],
    );
  }

  KontrakanModel _findKontrakan(String kontrakanId) {
    return MockData.kontrakanList.firstWhere(
      (k) => k.id == kontrakanId,
      orElse: () => MockData.kontrakanList.first,
    );
  }

  Future<void> _downloadReceipt(HoldBookingModel hold) async {
    setState(() => _downloadingHoldId = hold.id);
    try {
      final bytes = await ReceiptPdfGenerator.generateHoldReceipt(hold);
      final fileName = 'Kwitansi_${hold.id}.pdf';
      final result = await downloadPdfBytes(bytes, fileName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result != null
                ? 'Kwitansi $fileName berhasil diunduh.'
                : 'Kwitansi PDF berhasil dibuat.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal membuat kwitansi PDF: $e')));
    } finally {
      if (mounted) {
        setState(() => _downloadingHoldId = null);
      }
    }
  }

  void _showDirectionsSheet(SurveyBookingModel survey) {
    final kontrakan = _findKontrakan(survey.kontrakanId);
    final destination = LatLng(kontrakan.latitude, kontrakan.longitude);
    // Starting point along main road nearby so the route polyline gives clear visual direction
    final startPoint = LatLng(
      kontrakan.latitude - 0.0028,
      kontrakan.longitude - 0.0034,
    );
    final midTurnPoint = LatLng(
      kontrakan.latitude - 0.0008,
      kontrakan.longitude - 0.0022,
    );
    final routeCenter = LatLng(
      (startPoint.latitude + destination.latitude) / 2,
      (startPoint.longitude + destination.longitude) / 2,
    );
    final distanceMeters = const Distance().as(
      LengthUnit.Meter,
      startPoint,
      destination,
    );
    final googleMapsUrl =
        'https://www.google.com/maps/dir/?api=1&destination=${kontrakan.latitude},${kontrakan.longitude}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
                Row(
                  children: [
                    const Icon(
                      Icons.directions_rounded,
                      color: AppTheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Petunjuk Jalan & Rute Lokasi',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            kontrakan.title,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Interactive route map preview
                SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppTheme.border, width: 1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: routeCenter,
                          initialZoom: 15.3,
                          minZoom: 12,
                          maxZoom: 18,
                          backgroundColor: const Color(0xFFE2E8F0),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.sahlu.kontrakan_app',
                          ),
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: [startPoint, midTurnPoint, destination],
                                color: AppTheme.primary,
                                strokeWidth: 4.5,
                              ),
                            ],
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: startPoint,
                                width: 88,
                                height: 32,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.textPrimary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      'Titik Awal',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Marker(
                                point: destination,
                                width: 34,
                                height: 34,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.home_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Step-by-step Street Directions
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _routeStep(
                        '1',
                        'Menuju Jalan Utama',
                        'Arahkan perjalanan ke ${kontrakan.address}.',
                      ),
                      const SizedBox(height: 8),
                      _routeStep(
                        '2',
                        'Akses & Patokan Jalan',
                        '${kontrakan.gangName} • ${kontrakan.isCarAccessible ? "Bisa masuk mobil & motor" : "Disarankan kendaraan roda dua / jalan kaki"}',
                      ),
                      const SizedBox(height: 8),
                      _routeStep(
                        '3',
                        'Tiba di Lokasi Tujuan',
                        'Jarak rute ~${distanceMeters.round()} meter • ${kontrakan.distanceToCampus} (${kontrakan.latitude}, ${kontrakan.longitude}).',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text('Buka Navigasi Google Maps'),
                    onPressed: () async {
                      final launched = await openExternalUrl(googleMapsUrl);
                      if (!sheetContext.mounted) return;
                      if (!launched) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          SnackBar(content: Text('Link rute: $googleMapsUrl')),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _routeStep(String number, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppTheme.primary,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatCountdown(Duration remaining) {
    if (remaining.isNegative || remaining.inSeconds <= 0) {
      return 'Masa Hold Berakhir';
    }
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);
    return 'Sisa Hold: ${hours}j ${minutes.toString().padLeft(2, '0')}m ${seconds.toString().padLeft(2, '0')}d';
  }

  Future<void> _openWhatsAppOwner(SurveyBookingModel survey) async {
    final url = buildWhatsAppUrl(
      kOfficialWhatsAppNumber,
      'Halo Bapak/Ibu pemilik "${survey.kontrakanTitle}", saya ${survey.buyerName} sudah menjadwalkan survei pada ${AppTheme.formatDate(survey.surveyDate)} (${survey.timeSlot}).',
    );
    final ok = await openExternalUrl(url);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WhatsApp: $kOfficialWhatsAppNumber'),
        ),
      );
    }
  }

  void _confirmCancelSurvey(SurveyBookingModel survey) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Batalkan Jadwal Survei?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Jadwal survei untuk "${survey.kontrakanTitle}" akan dihapus dari daftar.',
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kembali'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.statusRedText,
            ),
            onPressed: () {
              MockData.mySurveys.removeWhere((s) => s.id == survey.id);
              MockData.notifyChanged();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Jadwal survei dibatalkan.')),
              );
            },
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
  }

  void _showRescheduleDialog(SurveyBookingModel survey) {
    int selectedOffset = 1;
    final slots = [
      '09:00 - 10:30 WIB (Pagi)',
      '13:30 - 15:00 WIB (Siang)',
      '16:30 - 18:00 WIB (Sore)',
      '19:00 - 20:30 WIB (Malam)',
    ];
    String selectedSlot = slots.contains(survey.timeSlot)
        ? survey.timeSlot
        : slots[1];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ubah Jadwal Survei',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [0, 1, 2].map((offset) {
                    final d = DateTime.now().add(Duration(days: offset));
                    final label = offset == 0
                        ? 'Hari Ini'
                        : offset == 1
                        ? 'Besok'
                        : 'Lusa';
                    final isSel = selectedOffset == offset;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: offset < 2 ? 8 : 0),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isSel
                                ? AppTheme.primarySubtle
                                : AppTheme.surface,
                            side: BorderSide(
                              color: isSel ? AppTheme.primary : AppTheme.border,
                            ),
                          ),
                          onPressed: () =>
                              setModalState(() => selectedOffset = offset),
                          child: Text(
                            '$label\n${AppTheme.formatDate(d)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedSlot,
                  decoration: const InputDecoration(
                    labelText: 'Pilih Sesi Jam',
                  ),
                  items: slots
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s, style: const TextStyle(fontSize: 12)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedSlot = v);
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final newDate = DateTime.now().add(
                        Duration(days: selectedOffset),
                      );
                      final idx = MockData.mySurveys.indexWhere(
                        (s) => s.id == survey.id,
                      );
                      if (idx != -1) {
                        MockData.mySurveys[idx] = survey.copyWith(
                          surveyDate: newDate,
                          timeSlot: selectedSlot,
                          status: 'Menunggu Konfirmasi',
                        );
                        MockData.notifyChanged();
                      }
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Jadwal survei berhasil diperbarui.'),
                        ),
                      );
                    },
                    child: const Text('Simpan Perubahan Jadwal'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSettlePaymentDialog(HoldBookingModel hold) {
    final remaining = hold.totalAmount - hold.dpAmount;
    int selectedMethod = 0; // 0: Midtrans Snap, 1: Simulasi Instan
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pelunasan Sewa Kontrakan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  hold.kontrakanTitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: AppTheme.cardDecoration,
                  child: Column(
                    children: [
                      _infoRow(
                        Icons.payments_outlined,
                        'Sisa Tagihan',
                        AppTheme.formatRupiah(remaining),
                      ),
                      const SizedBox(height: 4),
                      _infoRow(
                        Icons.key_outlined,
                        'PIN Keybox',
                        hold.selfCheckInCode,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  dense: true,
                  leading: Icon(
                    selectedMethod == 0
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: AppTheme.primary,
                  ),
                  title: const Text(
                    'Midtrans Snap (QRIS, VA Bank, GoPay, Kartu)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  onTap: () => setModalState(() => selectedMethod = 0),
                ),
                ListTile(
                  dense: true,
                  leading: Icon(
                    selectedMethod == 1
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: AppTheme.primary,
                  ),
                  title: const Text(
                    'Simulasi Pelunasan Instan (Mode Demo)',
                    style: TextStyle(fontSize: 12),
                  ),
                  onTap: () => setModalState(() => selectedMethod = 1),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading
                        ? null
                        : () async {
                            void markPaid(String statusLabel) {
                              final idx = MockData.myHolds.indexWhere(
                                (h) => h.id == hold.id,
                              );
                              if (idx != -1) {
                                MockData.myHolds[idx] = hold.copyWith(
                                  dpAmount: hold.totalAmount,
                                  paymentStatus: statusLabel,
                                );
                                MockData.notifyChanged();
                              }
                            }

                            if (selectedMethod == 1) {
                              markPaid('Lunas Penuh');
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Pelunasan berhasil! Kwitansi PDF sudah diperbarui.',
                                  ),
                                ),
                              );
                              return;
                            }

                            setModalState(() => isLoading = true);
                            final messenger = ScaffoldMessenger.of(context);
                            final session = MockData.currentSession;
                            final tx = await MidtransService.createTransaction(
                              kontrakanId: hold.kontrakanId,
                              kontrakanTitle: hold.kontrakanTitle,
                              amount: remaining,
                              paymentKind: 'pelunasan',
                              durationMonths: hold.durationMonths,
                              isSplitBill: hold.isSplitBill,
                              splitWithCount: hold.splitWithCount,
                              userId: session?.id,
                              customerName: session?.name,
                              customerEmail: session?.email,
                              customerPhone: session?.phone,
                            );
                            if (!ctx.mounted) return;
                            setModalState(() => isLoading = false);

                            if (!tx.isSuccess) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tx.missingServerKey
                                        ? 'MIDTRANS_SERVER_KEY belum diatur di Supabase Secrets.'
                                        : (tx.error ?? 'Gagal memulai pembayaran Midtrans.'),
                                  ),
                                ),
                              );
                              return;
                            }

                            final paid = await MidtransCheckoutDialog.show(
                              ctx,
                              orderId: tx.orderId!,
                              redirectUrl: tx.redirectUrl!,
                              amount: remaining,
                              title: 'Pelunasan Sewa - ${hold.kontrakanTitle}',
                              isSandbox: tx.isSandbox,
                            );
                            if (!ctx.mounted) return;
                            if (paid) {
                              markPaid('Lunas Penuh via Midtrans');
                              Navigator.pop(ctx);
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Pelunasan Midtrans terverifikasi! Kwitansi PDF sudah diperbarui.',
                                  ),
                                ),
                              );
                            }
                          },
                    child: isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            selectedMethod == 0
                                ? 'Bayar via Midtrans (${AppTheme.formatRupiah(remaining)})'
                                : 'Bayar Lunas (${AppTheme.formatRupiah(remaining)})',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
