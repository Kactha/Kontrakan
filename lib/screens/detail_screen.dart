import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../models/auth_session.dart';
import '../models/kontrakan_model.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/smart_image.dart';
import '../widgets/status_badge.dart';
import '../widgets/cost_calculator_widget.dart';
import '../widgets/survey_modal.dart';
import '../widgets/booking_modal.dart';
import 'chat_room_screen.dart';

class DetailScreen extends StatefulWidget {
  final KontrakanModel kontrakan;

  const DetailScreen({super.key, required this.kontrakan});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  int _currentImageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final k = widget.kontrakan;
    final isBookmarked = MockData.bookmarkedIds.contains(k.id);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Scrollable Content
          CustomScrollView(
            slivers: [
              // Clean Sliver App Bar with Image Carousel (No heavy gradient overlay)
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                backgroundColor: AppTheme.surface,
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.border, width: 1),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary, size: 18),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                actions: [
                  Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.border, width: 1),
                    ),
                    child: IconButton(
                      icon: Icon(
                        isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: isBookmarked ? AppTheme.primary : AppTheme.textPrimary,
                        size: 18,
                      ),
                      onPressed: () {
                        setState(() {
                          if (isBookmarked) {
                            MockData.bookmarkedIds.remove(k.id);
                          } else {
                            MockData.bookmarkedIds.add(k.id);
                          }
                          MockData.notifyChanged();
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 1),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            content: Text(
                              !isBookmarked
                                  ? 'Kontrakan disimpan ke favorit'
                                  : 'Dihapus dari favorit',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    children: [
                      if (k.imageUrls.isEmpty)
                        const SmartImage(
                          source: '',
                          fit: BoxFit.cover,
                          width: double.infinity,
                        )
                      else
                        PageView.builder(
                          itemCount: k.imageUrls.length,
                          onPageChanged: (idx) =>
                              setState(() => _currentImageIndex = idx),
                          itemBuilder: (context, idx) {
                            return SmartImage(
                              source: k.imageUrls[idx],
                              fit: BoxFit.cover,
                              width: double.infinity,
                            );
                          },
                        ),
                      // Carousel counter badge bottom right
                      if (k.imageUrls.isNotEmpty)
                        Positioned(
                          bottom: 12,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${_currentImageIndex + 1} / ${k.imageUrls.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Detail Body Content
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status & Distance Badges
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          StatusBadge(status: k.status, note: k.statusNote),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.border, width: 1),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.directions_walk, size: 14, color: AppTheme.primary),
                                const SizedBox(width: 4),
                                Text(
                                  k.distanceToCampus.split('(').first.trim(),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Title: 20px, FontWeight.w700, #0F172A
                      Text(
                        k.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Location & Gang (13px, FontWeight.w400, #64748B)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.place_outlined, size: 16, color: AppTheme.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${k.address} • ${k.gangName}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: AppTheme.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Verified Owner Card (Elevation 0, 1px border)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border, width: 1),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppTheme.primarySubtle,
                              child: const Icon(Icons.person_outline, color: AppTheme.primary, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        k.ownerName,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.verified, size: 14, color: AppTheme.primary),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Pemilik Terverifikasi KTP & Surat Kepemilikan',
                                    style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(Icons.star_rounded, size: 18, color: Color(0xFFF59E0B)),
                                const SizedBox(width: 2),
                                Text(
                                  k.rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(
                            Icons.chat_rounded,
                            size: 16,
                            color: Color(0xFF15803D),
                          ),
                          label: const Text(
                            'Chat ke WA ($kOfficialWhatsAppNumber)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF15803D),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: const Color(0xFFF0FDF4),
                            side: const BorderSide(color: Color(0xFF86EFAC)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final url = buildWhatsAppUrl(
                              kOfficialWhatsAppNumber,
                              'Halo, saya tertarik dengan unit "${k.title}" (${AppTheme.formatRupiah(k.monthlyPrice)}/bln) di KontrakanKita.',
                            );
                            final ok = await openExternalUrl(url);
                            if (!mounted) return;
                            if (!ok) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'WhatsApp: $kOfficialWhatsAppNumber',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Tata Ruang Petakan (Standar 3 Sekat)
                      const Text(
                        'Tata Ruang Petakan (Standar 3 Sekat)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _buildLayoutRoom('1. R. Tamu Depan', 'Area santai & parkir motor teras'),
                          const SizedBox(width: 8),
                          _buildLayoutRoom('2. Kamar Tidur', 'Privasi bersekat pintu / partisi'),
                          const SizedBox(width: 8),
                          _buildLayoutRoom('3. Dapur & KM', 'Wastafel, toren & kloset dalam'),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Audit Kualitas Fasilitas & Akses Lingkungan
                      const Text(
                        'Audit Fasilitas & Akses Lingkungan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border, width: 1),
                        ),
                        child: Column(
                          children: [
                            _buildAuditItem(
                              Icons.water_drop_outlined,
                              'Kualitas Sumber Air',
                              k.waterSource,
                            ),
                            const Divider(height: 20, color: AppTheme.border),
                            _buildAuditItem(
                              Icons.bolt_outlined,
                              'Daya Listrik Mandiri',
                              'Token Prabayar ${k.electricityWatt} VA (Beli sendiri sesuai kebutuhan)',
                            ),
                            const Divider(height: 20, color: AppTheme.border),
                            _buildAuditItem(
                              Icons.flood_outlined,
                              'Riwayat Bebas Banjir',
                              k.isFloodFree
                                  ? 'Aman 100% (Dataran tinggi & drainase lancar)'
                                  : 'Rawan genangan saat cuaca ekstrem',
                            ),
                            const Divider(height: 20, color: AppTheme.border),
                            _buildAuditItem(
                              Icons.two_wheeler_outlined,
                              'Akses Kendaraan Gang',
                              k.isCarAccessible
                                  ? 'Bisa Masuk & Parkir Mobil'
                                  : 'Khusus Akses Motor (Gang Paving 1.8 Meter)',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Cost Calculator
                      CostCalculatorWidget(kontrakan: k),
                      const SizedBox(height: 24),

                      // Deskripsi Unit
                      const Text(
                        'Deskripsi Unit & Lingkungan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        k.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Fasilitas Lengkap
                      const Text(
                        'Fasilitas Lengkap',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: k.facilities.map((f) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppTheme.border, width: 1),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.check, size: 14, color: AppTheme.primary),
                                const SizedBox(width: 6),
                                Text(
                                  f,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),

                      // Ulasan Penghuni
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Ulasan Penghuni (${k.reviews.length})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B)),
                              const SizedBox(width: 4),
                              Text(
                                '${k.rating} / 5.0',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (k.reviews.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Belum ada ulasan untuk kontrakan ini.',
                            style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                        )
                      else
                        ...k.reviews.map((r) => _buildReviewCard(r)),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Clean Bottom Action Bar (Border on top, no drop shadow)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                border: Border(
                  top: BorderSide(color: AppTheme.border, width: 1),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    // Price info
                    Expanded(
                      flex: 4,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Harga Sewa',
                            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                          ),
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: AppTheme.formatRupiah(k.monthlyPrice),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primary,
                                  ),
                                ),
                                const TextSpan(
                                  text: ' /bln',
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
                    const SizedBox(width: 6),

                    // Chat button (in-app buyer <-> owner)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        minimumSize: const Size(42, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        final buyer = MockData.currentSession ??
                            const UserSession(
                              id: 'buyer-guest',
                              name: 'Calon Penyewa',
                              email: 'penyewa@sahlu.id',
                              phone: '081234567890',
                              role: UserRole.buyer,
                            );
                        final conv = MockData.getOrCreateConversation(
                          kontrakan: k,
                          buyerSession: buyer,
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatRoomScreen(
                              conversation: conv,
                              session: buyer,
                            ),
                          ),
                        );
                      },
                      child: const Icon(Icons.chat_outlined, size: 18),
                    ),
                    const SizedBox(width: 6),

                    // Button 1: Jadwal Survei
                    Expanded(
                      flex: 5,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          SurveyModal.show(
                            context,
                            kontrakan: k,
                            onSurveyScheduled: () => setState(() {}),
                          );
                        },
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Jadwal Survei'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Button 2: Tahan Unit 24h
                    Expanded(
                      flex: 6,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                          backgroundColor: k.status == UnitStatus.penuh
                              ? const Color(0xFF94A3B8)
                              : AppTheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: k.status == UnitStatus.penuh
                            ? null
                            : () {
                                BookingModal.show(
                                  context,
                                  kontrakan: k,
                                  onBooked: () => setState(() {}),
                                );
                              },
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            k.status == UnitStatus.penuh ? 'Unit Penuh' : 'Tahan Unit (DP)',
                          ),
                        ),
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

  Widget _buildLayoutRoom(String title, String subtitle) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 10,
                color: AppTheme.textSecondary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuditItem(IconData icon, String title, String subtitle) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.border, width: 1),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 18),
        ),
        const SizedBox(width: 12),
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
              const SizedBox(height: 2),
              Text(
                subtitle,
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

  Widget _buildReviewCard(ReviewModel r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.authorName,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    r.role,
                    style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                  const SizedBox(width: 2),
                  Text(
                    r.rating.toStringAsFixed(1),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.statusGreenBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.statusGreenBorder, width: 1),
            ),
            child: Text(
              r.highlight,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.statusGreenText,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            r.comment,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
