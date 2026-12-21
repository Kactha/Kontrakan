import 'package:flutter/material.dart';
import '../models/kontrakan_model.dart';
import '../data/mock_data.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  int _activeSegment = 0; // 0: KontrakBareng (Patungan), 1: Oper Kontrak

  // Quick Split-bill tool state
  final TextEditingController _rentCtrl = TextEditingController(text: '1000000');
  final TextEditingController _utilityCtrl = TextEditingController(text: '150000');
  int _splitPeople = 2;

  @override
  void dispose() {
    _rentCtrl.dispose();
    _utilityCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Komunitas & Solusi Hemat'),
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
                _buildSegmentButton(0, 'Cari Teman Patungan'),
                _buildSegmentButton(1, 'Oper Sisa Kontrak'),
              ],
            ),
          ),
        ),
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: MockData.version,
        builder: (context, _, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            child: _activeSegment == 0 ? _buildPatunganTab() : _buildOperKontrakTab(),
          );
        },
      ),
    );
  }

  Widget _buildSegmentButton(int index, String title) {
    final isSelected = _activeSegment == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeSegment = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isSelected ? Border.all(color: AppTheme.border, width: 1) : null,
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

  Widget _buildPatunganTab() {
    final int rent = int.tryParse(_rentCtrl.text) ?? 0;
    final int utility = int.tryParse(_utilityCtrl.text) ?? 0;
    final int total = rent + utility;
    final int perPerson = _splitPeople > 0 ? (total / _splitPeople).round() : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Split Bill Calculator Box (Elevation 0, 1px border)
        Container(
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
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primarySubtle,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.calculate_outlined, color: AppTheme.primary, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Kalkulator Bagi Tagihan (Split Bill)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _rentCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                      decoration: const InputDecoration(
                        labelText: 'Sewa Pokok (Rp)',
                        labelStyle: TextStyle(fontSize: 11),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _utilityCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                      decoration: const InputDecoration(
                        labelText: 'Listrik+Air+WiFi (Rp)',
                        labelStyle: TextStyle(fontSize: 11),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Dibagi ke:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [2, 3, 4].map((count) {
                            final isSel = _splitPeople == count;
                            return Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: InkWell(
                                onTap: () => setState(() => _splitPeople = count),
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: isSel ? AppTheme.primary : AppTheme.surface,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isSel ? AppTheme.primary : AppTheme.border,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    '$count orang',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isSel ? FontWeight.w600 : FontWeight.w500,
                                      color: isSel ? Colors.white : AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.statusGreenBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.statusGreenBorder, width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Iuran per Orang / bln:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.statusGreenText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${AppTheme.formatRupiah(perPerson)} / org',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.statusGreenText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Section Title: 16px, FontWeight.w600
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Ajakan Patungan Aktif',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline, color: AppTheme.primary, size: 22),
              tooltip: 'Buat Ajakan Patungan Baru',
              onPressed: _showAddRoommateSheet,
            ),
          ],
        ),
        const SizedBox(height: 8),

        ...MockData.roommatePosts.map((rm) => _buildRoommateCard(rm)),
      ],
    );
  }

  Widget _buildRoommateCard(RoommatePostModel rm) {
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
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.network(
                  rm.userAvatar,
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 36,
                    height: 36,
                    color: AppTheme.primarySubtle,
                    child: const Icon(Icons.person, size: 18, color: AppTheme.primary),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rm.requesterName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      rm.campusMajor,
                      style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.primarySubtle,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.primaryBorder, width: 1),
                ),
                child: Text(
                  'Cari ${rm.neededCount} Orang',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryDark,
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
                const Icon(Icons.apartment_outlined, size: 16, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${rm.kontrakanTitle} (${rm.address})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Kriteria: "${rm.preferences}"',
            style: const TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Biaya Patungan', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                    Text(
                      '${AppTheme.formatRupiah(rm.sharePriceMonthly)} / bln',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.chat_outlined, size: 14),
                label: const Text('Kirim Pesan', style: TextStyle(fontSize: 11)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: const Size(0, 36),
                ),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final waUrl = buildWhatsAppUrl(
                    rm.phoneContact,
                    'Halo ${rm.requesterName}, saya tertarik patungan kontrakan "${rm.kontrakanTitle}" dari Sahlu Kontrakan.',
                  );
                  final ok = await openExternalUrl(waUrl);
                  if (!mounted) return;
                  if (!ok) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('Hubungi WhatsApp ${rm.requesterName}: ${rm.phoneContact}'),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOperKontrakTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Explanatory Banner (Pastel subtle, 1px border)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.statusAmberBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.statusAmberBorder, width: 1),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.repeat, color: AppTheme.statusAmberText, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Marketplace Oper Kontrak Resmi (Disetujui Pemilik)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.statusAmberText,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Uang sewa tidak hangus saat pindah kerja/lulus mendadak. Penyewa baru dapat harga sewa miring jangka pendek (1-4 bulan).',
                      style: TextStyle(fontSize: 11, color: AppTheme.statusAmberText, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.add_circle_outline, size: 16),
            label: const Text('Ajukan Oper Kontrak Saya'),
            onPressed: _showAddOperSheet,
          ),
        ),
        const SizedBox(height: 16),

        ...MockData.operKontrakList.map((op) => _buildOperCard(op)),
      ],
    );
  }

  Widget _buildOperCard(OperKontrakModel op) {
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.statusGreenBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.statusGreenBorder, width: 1),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified, size: 12, color: AppTheme.statusGreenText),
                    SizedBox(width: 4),
                    Text(
                      'Disetujui Pemilik',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.statusGreenText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.border, width: 1),
                ),
                child: Text(
                  'Sisa ${op.remainingMonths} Bulan',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            op.kontrakanTitle,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            op.address,
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            'Alasan Oper: "${op.reason}"',
            style: const TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.border, width: 1),
            ),
            child: Row(
              children: [
                const Icon(Icons.inventory_2_outlined, size: 14, color: AppTheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Perabot Ditinggal: ${op.includedFurnitures}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Normal: ${AppTheme.formatRupiah(op.originalPrice)}',
                      style: const TextStyle(
                        fontSize: 10,
                        decoration: TextDecoration.lineThrough,
                        color: AppTheme.textMuted,
                      ),
                    ),
                    Text(
                      '${AppTheme.formatRupiah(op.takeOverPrice)} / bln',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: const Size(0, 36),
                ),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final waUrl = buildWhatsAppUrl(
                    op.tenantPhone,
                    'Halo ${op.currentTenantName}, saya berminat ambil oper sewa "${op.kontrakanTitle}" di Sahlu Kontrakan.',
                  );
                  final ok = await openExternalUrl(waUrl);
                  if (!mounted) return;
                  if (!ok) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('Hubungi ${op.currentTenantName}: ${op.tenantPhone}'),
                      ),
                    );
                  }
                },
                child: const Text('Ambil Oper Sewa', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddRoommateSheet() {
    final titleCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final majorCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '500000');
    final neededCtrl = TextEditingController(text: '1');
    final prefCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(
      text: MockData.currentSession?.phone ?? '081234567890',
    );
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 14,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Buat Ajakan Patungan Baru',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Kontrakan'),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Alamat / Area'),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: majorCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Kampus / Pekerjaan',
                      hintText: 'Contoh: Informatika ITB 2024',
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Patungan/bln (Rp)'),
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Nominal valid' : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: neededCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Butuh (Orang)'),
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Minimal 1' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: prefCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Kriteria Teman Sekontrakan',
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'No. WhatsApp'),
                    validator: (v) => (v?.trim().length ?? 0) < 9 ? 'No. WA valid' : null,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        MockData.roommatePosts.insert(
                          0,
                          RoommatePostModel(
                            id: 'rm-${DateTime.now().millisecondsSinceEpoch}',
                            kontrakanTitle: titleCtrl.text.trim(),
                            address: addressCtrl.text.trim(),
                            requesterName:
                                MockData.currentSession?.name ?? 'Pengguna Sahlu',
                            campusMajor: majorCtrl.text.trim(),
                            sharePriceMonthly: int.parse(priceCtrl.text.trim()),
                            neededCount: int.parse(neededCtrl.text.trim()),
                            preferences: prefCtrl.text.trim(),
                            userAvatar:
                                'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=200&q=80',
                            phoneContact: phoneCtrl.text.trim(),
                          ),
                        );
                        MockData.notifyChanged();
                        Navigator.pop(ctx);
                      },
                      child: const Text('Terbitkan Ajakan Patungan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAddOperSheet() {
    final titleCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final monthsCtrl = TextEditingController(text: '3');
    final origPriceCtrl = TextEditingController(text: '1000000');
    final operPriceCtrl = TextEditingController(text: '750000');
    final reasonCtrl = TextEditingController();
    final furnitureCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(
      text: MockData.currentSession?.phone ?? '081234567890',
    );
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 14,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ajukan Oper Sisa Kontrak',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Kontrakan'),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Alamat Lengkap'),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: monthsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Sisa (Bulan)'),
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Minimal 1' : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: origPriceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Harga Normal'),
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Valid' : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: operPriceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Harga Oper'),
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Valid' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(labelText: 'Alasan Oper Kontrak'),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: furnitureCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Perabot yang Ditinggal',
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'No. WhatsApp'),
                    validator: (v) => (v?.trim().length ?? 0) < 9 ? 'No. WA valid' : null,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        MockData.operKontrakList.insert(
                          0,
                          OperKontrakModel(
                            id: 'op-${DateTime.now().millisecondsSinceEpoch}',
                            kontrakanTitle: titleCtrl.text.trim(),
                            address: addressCtrl.text.trim(),
                            remainingMonths: int.parse(monthsCtrl.text.trim()),
                            originalPrice: int.parse(origPriceCtrl.text.trim()),
                            takeOverPrice: int.parse(operPriceCtrl.text.trim()),
                            reason: reasonCtrl.text.trim(),
                            includedFurnitures: furnitureCtrl.text.trim(),
                            currentTenantName:
                                MockData.currentSession?.name ?? 'Penyewa Aktif',
                            tenantPhone: phoneCtrl.text.trim(),
                            isOwnerApproved: true,
                          ),
                        );
                        MockData.notifyChanged();
                        Navigator.pop(ctx);
                      },
                      child: const Text('Ajukan Oper Kontrak'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
