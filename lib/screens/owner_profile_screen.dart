import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../data/mock_data.dart';
import '../models/auth_session.dart';
import '../models/kontrakan_model.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/smart_image.dart';

class OwnerProfileScreen extends StatefulWidget {
  final UserSession session;
  final ValueChanged<UserSession> onSessionUpdated;

  const OwnerProfileScreen({
    super.key,
    required this.session,
    required this.onSessionUpdated,
  });

  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _summaryCtrl;
  late final TextEditingController _areaCtrl;
  late final TextEditingController _addressCtrl;
  String? _avatarUrl;
  bool _isUploadingAvatar = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final isDemo = MockData.isDemoEmail(widget.session.email);
    _nameCtrl = TextEditingController(text: widget.session.name);
    _phoneCtrl = TextEditingController(text: widget.session.phone);
    _summaryCtrl = TextEditingController(
      text: widget.session.propertySummary ??
          (isDemo ? 'Pemilik 4 Pintu Petakan • Gang Mawar' : ''),
    );
    _areaCtrl = TextEditingController(
      text: widget.session.cityArea ?? '',
    );
    _addressCtrl = TextEditingController(
      text: widget.session.address ??
          (isDemo ? 'Jl. Tubagus Ismail Bawah No. 14, Bandung' : ''),
    );
    _avatarUrl = widget.session.avatarUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _summaryCtrl.dispose();
    _areaCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    setState(() => _isUploadingAvatar = true);
    try {
      final picked = await pickImageBytes();
      if (picked == null) return;

      String url;
      if (SupabaseConfig.isConfigured) {
        final uploaded = await SupabaseService.uploadImage(
          bytes: picked.bytes,
          fileName: picked.name,
          mimeType: picked.mimeType,
          folder: 'avatars',
        );
        url = uploaded ?? picked.toDataUrl();
      } else {
        url = picked.toDataUrl();
      }

      if (!mounted) return;
      setState(() => _avatarUrl = url);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SupabaseConfig.isConfigured
                ? 'Foto profil diunggah ke Supabase Storage.'
                : 'Foto profil dipilih (tersimpan lokal di browser).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengunggah foto: $e')),
      );
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);

    final updated = widget.session.copyWith(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      propertySummary: _summaryCtrl.text.trim(),
      cityArea: _areaCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      avatarUrl: _avatarUrl,
    );

    MockData.saveSession(updated);
    final accIdx = MockData.registeredAccounts
        .indexWhere((a) => a.email == updated.email);
    if (accIdx != -1) {
      MockData.registeredAccounts[accIdx] =
          MockData.registeredAccounts[accIdx].copyWith(
        name: updated.name,
        phone: updated.phone,
      );
      MockData.saveToStorage();
    }

    if (SupabaseConfig.isConfigured) {
      await SupabaseService.updateProfile(updated);
    }

    widget.onSessionUpdated(updated);
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          SupabaseConfig.isConfigured
              ? 'Profil berhasil disimpan & disinkronkan ke Supabase.'
              : 'Profil pemilik berhasil diperbarui.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: MockData.version,
      builder: (context, _, _) {
        final ownerUnits = MockData.unitsForOwner(widget.session);
        final totalUnits = ownerUnits.length;
        final availableUnits = ownerUnits
            .where((k) => k.status == UnitStatus.tersedia)
            .length;
        final estMonthlyRevenue = ownerUnits
            .where((k) => k.status == UnitStatus.penuh)
            .fold<int>(0, (sum, k) => sum + k.monthlyPrice);

        return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Profil Pemilik')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar & Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.cardDecoration,
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        ClipOval(
                          child: SizedBox(
                            width: 84,
                            height: 84,
                            child: (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                                ? SmartImage(source: _avatarUrl!, fit: BoxFit.cover)
                                : Container(
                                    color: AppTheme.primarySubtle,
                                    child: Center(
                                      child: Text(
                                        widget.session.name.isNotEmpty
                                            ? widget.session.name[0].toUpperCase()
                                            : 'P',
                                        style: const TextStyle(
                                          fontSize: 32,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.primaryDark,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        Material(
                          color: AppTheme.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _isUploadingAvatar ? null : _pickAvatar,
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: _isUploadingAvatar
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.camera_alt_outlined,
                                      color: Colors.white, size: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.session.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.session.email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.statusGreenBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.statusGreenBorder),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified,
                              size: 13, color: AppTheme.statusGreenText),
                          SizedBox(width: 4),
                          Text(
                            'Pemilik Terverifikasi',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.statusGreenText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1, color: AppTheme.border),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _statBox('Total Unit', '$totalUnits'),
                        const SizedBox(width: 8),
                        _statBox('Tersedia', '$availableUnits'),
                        const SizedBox(width: 8),
                        _statBox(
                          'Terisi/bln',
                          estMonthlyRevenue > 0
                              ? AppTheme.formatRupiah(estMonthlyRevenue)
                              : 'Rp 0',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Profile Form
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informasi Akun & Usaha',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Pemilik / Pengelola',
                        prefixIcon: Icon(Icons.person_outline, size: 18),
                      ),
                      validator: (v) =>
                          (v?.trim().length ?? 0) < 3 ? 'Minimal 3 karakter' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'No. WhatsApp Aktif',
                        prefixIcon: Icon(Icons.phone_outlined, size: 18),
                      ),
                      validator: (v) =>
                          (v?.trim().length ?? 0) < 9 ? 'Nomor tidak valid' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _summaryCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Ringkasan Properti',
                        hintText: 'Contoh: Pemilik 4 Pintu Petakan • Gang Mawar',
                        prefixIcon: Icon(Icons.home_work_outlined, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _areaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Wilayah Utama',
                        hintText: 'Contoh: Bandung Dago, Depok, Bekasi',
                        prefixIcon: Icon(Icons.location_on_outlined, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Alamat Kantor / Rumah Induk',
                        prefixIcon: Icon(Icons.map_outlined, size: 18),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(
                          _isSaving ? 'Menyimpan...' : 'Simpan Profil Pemilik',
                        ),
                        onPressed: _isSaving ? null : _saveProfile,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
        );
      },
    );
  }

  Widget _statBox(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
