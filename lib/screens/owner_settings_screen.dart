import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../data/mock_data.dart';
import '../models/auth_session.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class OwnerSettingsScreen extends StatefulWidget {
  final UserSession session;
  final VoidCallback onLogout;

  const OwnerSettingsScreen({
    super.key,
    required this.session,
    required this.onLogout,
  });

  @override
  State<OwnerSettingsScreen> createState() => _OwnerSettingsScreenState();
}

class _OwnerSettingsScreenState extends State<OwnerSettingsScreen> {
  late OwnerSettingsModel _settings;
  late final TextEditingController _pinCtrl;
  late final TextEditingController _hoursCtrl;
  late final TextEditingController _sbUrlCtrl;
  late final TextEditingController _sbKeyCtrl;
  bool _testingConnection = false;
  String? _connectionStatus;
  bool _connectionOk = false;

  @override
  void initState() {
    super.initState();
    _settings = MockData.ownerSettings;
    _pinCtrl = TextEditingController(text: _settings.defaultKeyboxPin);
    _hoursCtrl = TextEditingController(text: _settings.surveyHours);
    _sbUrlCtrl = TextEditingController(text: SupabaseConfig.url);
    _sbKeyCtrl = TextEditingController(text: SupabaseConfig.anonKey);
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _hoursCtrl.dispose();
    _sbUrlCtrl.dispose();
    _sbKeyCtrl.dispose();
    super.dispose();
  }

  void _updateSettings(OwnerSettingsModel next) {
    setState(() => _settings = next);
    MockData.ownerSettings = next;
    MockData.notifyChanged();
  }

  Future<void> _saveSupabaseAndTest() async {
    SupabaseConfig.save(url: _sbUrlCtrl.text, anonKey: _sbKeyCtrl.text);
    setState(() {
      _testingConnection = true;
      _connectionStatus = null;
    });

    final err = await SupabaseService.testConnection();
    if (!mounted) return;
    setState(() {
      _testingConnection = false;
      _connectionOk = err == null;
      _connectionStatus = err ??
          'Berhasil terhubung ke Supabase! Login, upload gambar, & chat siap memakai database cloud.';
    });
  }

  void _clearSupabaseConfig() {
    SupabaseConfig.save(url: '', anonKey: '');
    SupabaseConfig.saveAccessToken(null);
    _sbUrlCtrl.clear();
    _sbKeyCtrl.clear();
    setState(() {
      _connectionOk = false;
      _connectionStatus = 'Kembali ke mode penyimpanan lokal (browser).';
    });
  }

  void _showChangePasswordDialog() {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Ubah Kata Sandi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: oldCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Kata Sandi Lama'),
                validator: (v) =>
                    (v?.isEmpty ?? true) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Kata Sandi Baru'),
                validator: (v) =>
                    (v?.length ?? 0) < 6 ? 'Minimal 6 karakter' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final messenger = ScaffoldMessenger.of(context);
              final newPass = newCtrl.text;
              if (SupabaseConfig.isConfigured &&
                  SupabaseConfig.accessToken != null) {
                final err = await SupabaseService.updatePassword(newPass);
                if (!ctx.mounted) return;
                if (err != null) {
                  Navigator.pop(ctx);
                  messenger.showSnackBar(SnackBar(content: Text(err)));
                  return;
                }
              }
              final idx = MockData.registeredAccounts
                  .indexWhere((a) => a.email == widget.session.email);
              if (idx != -1) {
                MockData.registeredAccounts[idx] =
                    MockData.registeredAccounts[idx].copyWith(
                  password: newPass,
                );
                MockData.saveToStorage();
              }
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                const SnackBar(content: Text('Kata sandi berhasil diperbarui.')),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _confirmResetData() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Reset Data Lokal?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: const Text(
          'Semua perubahan lokal (chat, favorit, akun terdaftar lokal, & pengaturan) akan dikembalikan ke default.',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.statusRedText,
            ),
            onPressed: () {
              MockData.resetLocalData();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Data lokal berhasil direset.')),
              );
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isConnected = SupabaseConfig.isConfigured;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Pengaturan Pemilik')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Notifikasi & Operasional
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notifikasi & Operasional',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Notifikasi Permintaan Survei',
                        style: TextStyle(fontSize: 13)),
                    subtitle: const Text('Beri tahu saat ada jadwal survei masuk',
                        style: TextStyle(fontSize: 11)),
                    value: _settings.notifySurvey,
                    onChanged: (v) =>
                        _updateSettings(_settings.copyWith(notifySurvey: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Notifikasi Pesan Chat Baru',
                        style: TextStyle(fontSize: 13)),
                    subtitle: const Text('Tampilkan badge pesan belum dibaca',
                        style: TextStyle(fontSize: 11)),
                    value: _settings.notifyChat,
                    onChanged: (v) =>
                        _updateSettings(_settings.copyWith(notifyChat: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Setujui Survei Otomatis',
                        style: TextStyle(fontSize: 13)),
                    subtitle: const Text(
                        'Survei baru langsung berstatus Disetujui Pemilik',
                        style: TextStyle(fontSize: 11)),
                    value: _settings.autoApproveSurvey,
                    onChanged: (v) => _updateSettings(
                      _settings.copyWith(autoApproveSurvey: v),
                    ),
                  ),
                  const Divider(height: 18, color: AppTheme.border),
                  TextField(
                    controller: _pinCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Template PIN Keybox Default',
                      hintText: 'Contoh: PIN-8821',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _hoursCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Jam Operasional Survei',
                      hintText: 'Contoh: 08:00 - 20:00 WIB',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.save_outlined, size: 16),
                      label: const Text('Simpan Pengaturan Operasional'),
                      onPressed: () {
                        _updateSettings(
                          _settings.copyWith(
                            defaultKeyboxPin: _pinCtrl.text.trim(),
                            surveyHours: _hoursCtrl.text.trim(),
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Pengaturan operasional disimpan.'),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Database Supabase Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Database Cloud (Supabase)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isConnected
                              ? AppTheme.statusGreenBg
                              : AppTheme.statusAmberBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isConnected
                                ? AppTheme.statusGreenBorder
                                : AppTheme.statusAmberBorder,
                          ),
                        ),
                        child: Text(
                          isConnected ? 'Terkonfigurasi' : 'Mode Lokal',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isConnected
                                ? AppTheme.statusGreenText
                                : AppTheme.statusAmberText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Masukkan Project URL & Publishable Key (sb_publishable_...) atau Anon Key Supabase untuk mengaktifkan Auth, upload gambar Storage, dan chat online. Jangan pernah memakai Secret/service_role key di aplikasi client. Script SQL tersedia di supabase/schema.sql.',
                    style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _sbUrlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Supabase Project URL',
                      hintText: 'https://xxxx.supabase.co',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _sbKeyCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Publishable Key / Legacy Anon Key',
                      hintText: 'sb_publishable_... atau eyJhbGci...',
                    ),
                  ),
                  if (_connectionStatus != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _connectionOk
                            ? AppTheme.statusGreenBg
                            : AppTheme.statusAmberBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _connectionOk
                              ? AppTheme.statusGreenBorder
                              : AppTheme.statusAmberBorder,
                        ),
                      ),
                      child: Text(
                        _connectionStatus!,
                        style: TextStyle(
                          fontSize: 11,
                          color: _connectionOk
                              ? AppTheme.statusGreenText
                              : AppTheme.statusAmberText,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: _testingConnection
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.cloud_done_outlined, size: 16),
                          label: const Text(
                            'Simpan & Tes',
                            style: TextStyle(fontSize: 12),
                          ),
                          onPressed:
                              _testingConnection ? null : _saveSupabaseAndTest,
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _clearSupabaseConfig,
                        child: const Text('Hapus', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Keamanan & Akun
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: AppTheme.cardDecoration,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_reset_outlined,
                        color: AppTheme.primary),
                    title: const Text('Ubah Kata Sandi',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: _showChangePasswordDialog,
                  ),
                  const Divider(height: 1, color: AppTheme.border),
                  ListTile(
                    leading: const Icon(Icons.restore_outlined,
                        color: AppTheme.statusAmberText),
                    title: const Text('Reset Data Demo Lokal',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: _confirmResetData,
                  ),
                  const Divider(height: 1, color: AppTheme.border),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded,
                        color: AppTheme.statusRedText),
                    title: const Text(
                      'Keluar dari Sesi Pemilik',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.statusRedText,
                      ),
                    ),
                    onTap: widget.onLogout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
