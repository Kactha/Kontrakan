import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../data/mock_data.dart';
import '../models/auth_session.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  final ValueChanged<UserSession> onLoginSuccess;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  UserRole _selectedRole = UserRole.buyer;
  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _authError;

  static const _demoBuyerEmail = 'penyewa@sahlu.id';
  static const _demoBuyerPass = 'pembeli123';
  static const _demoOwnerEmail = 'pemilik@sahlu.id';
  static const _demoOwnerPass = 'pemilik123';

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _selectRole(UserRole role) {
    if (_selectedRole == role) return;
    setState(() {
      _selectedRole = role;
      _authError = null;
      _nameController.clear();
      _phoneController.clear();
      _emailController.clear();
      _passwordController.clear();
    });
  }

  void _toggleRegisterMode(bool register) {
    setState(() {
      _isRegisterMode = register;
      _authError = null;
    });
  }

  void _fillDemoCredentials() {
    setState(() {
      _isRegisterMode = false;
      _authError = null;
      if (_selectedRole == UserRole.buyer) {
        _emailController.text = _demoBuyerEmail;
        _passwordController.text = _demoBuyerPass;
      } else {
        _emailController.text = _demoOwnerEmail;
        _passwordController.text = _demoOwnerPass;
      }
    });
  }

  Future<void> _submitAuth() async {
    setState(() => _authError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (SupabaseConfig.isConfigured &&
        email != _demoBuyerEmail &&
        email != _demoOwnerEmail) {
      setState(() => _isSubmitting = true);
      final result = _isRegisterMode
          ? await SupabaseService.signUp(
              name: _nameController.text.trim(),
              email: email,
              phone: _phoneController.text.trim(),
              password: password,
              role: _selectedRole,
            )
          : await SupabaseService.signIn(
              email: email,
              password: password,
              expectedRole: _selectedRole,
            );
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      if (result.error != null) {
        setState(() => _authError = result.error);
        return;
      }
      if (result.session != null) {
        MockData.saveSession(result.session);
        widget.onLoginSuccess(result.session!);
        return;
      }
    }

    if (_isRegisterMode) {
      if (email == _demoBuyerEmail || email == _demoOwnerEmail) {
        setState(() => _authError = 'Email demo sudah terdaftar. Gunakan email lain.');
        return;
      }
      final exists = MockData.registeredAccounts.any((a) => a.email == email);
      if (exists) {
        setState(() => _authError = 'Email sudah terdaftar. Silakan masuk.');
        return;
      }

      final account = RegisteredAccount(
        name: _nameController.text.trim(),
        email: email,
        phone: _phoneController.text.trim(),
        password: password,
        role: _selectedRole,
      );
      MockData.registeredAccounts.add(account);
      MockData.saveToStorage();

      final session = UserSession(
        id: MockData.deterministicAccountId(_selectedRole, account.email),
        name: account.name,
        email: account.email,
        phone: account.phone,
        role: _selectedRole,
        propertySummary: _selectedRole == UserRole.owner
            ? 'Pemilik Kontrakan • ${account.email}'
            : null,
      );
      MockData.saveSession(session);
      widget.onLoginSuccess(session);
      return;
    }

    // Login Mode: Check cross-role demo or registered accounts
    if (_selectedRole == UserRole.buyer && email == _demoOwnerEmail) {
      setState(() {
        _authError =
            'Email ini terdaftar sebagai Pemilik. Silakan masuk melalui tab Pemilik Kontrakan.';
      });
      return;
    }

    if (_selectedRole == UserRole.owner && email == _demoBuyerEmail) {
      setState(() {
        _authError =
            'Email ini terdaftar sebagai Pembeli. Silakan masuk melalui tab Pembeli / Penyewa.';
      });
      return;
    }

    if (email == _demoBuyerEmail && password != _demoBuyerPass) {
      setState(() => _authError = 'Kata sandi demo pembeli salah (gunakan: pembeli123).');
      return;
    }

    if (email == _demoOwnerEmail && password != _demoOwnerPass) {
      setState(() => _authError = 'Kata sandi demo pemilik salah (gunakan: pemilik123).');
      return;
    }

    // Check registered accounts
    final registeredIdx =
        MockData.registeredAccounts.indexWhere((a) => a.email == email);
    if (registeredIdx != -1) {
      final acc = MockData.registeredAccounts[registeredIdx];
      if (acc.role != _selectedRole) {
        setState(() {
          _authError = acc.role == UserRole.owner
              ? 'Email ini terdaftar sebagai Pemilik. Silakan pindah ke tab Pemilik Kontrakan.'
              : 'Email ini terdaftar sebagai Pembeli. Silakan pindah ke tab Pembeli / Penyewa.';
        });
        return;
      }
      if (acc.password != password) {
        setState(() => _authError = 'Kata sandi tidak cocok.');
        return;
      }
      final expectedId = MockData.deterministicAccountId(acc.role, acc.email);
      final savedProfile = MockData.loadSavedProfile(acc.email);
      final session = savedProfile != null && savedProfile.role == acc.role
          ? UserSession(
              id: expectedId,
              name: savedProfile.name,
              email: savedProfile.email,
              phone: savedProfile.phone,
              role: savedProfile.role,
              propertySummary: savedProfile.propertySummary,
              avatarUrl: savedProfile.avatarUrl,
              cityArea: savedProfile.cityArea,
              address: savedProfile.address,
            )
          : UserSession(
              id: expectedId,
              name: acc.name,
              email: acc.email,
              phone: acc.phone,
              role: acc.role,
              propertySummary: acc.role == UserRole.owner
                  ? 'Pemilik Kontrakan • ${acc.email}'
                  : null,
            );
      MockData.saveSession(session);
      widget.onLoginSuccess(session);
      return;
    }

    final expectedId = MockData.deterministicAccountId(_selectedRole, email);
    final savedProfile = MockData.loadSavedProfile(email);
    final session = savedProfile != null && savedProfile.role == _selectedRole
        ? UserSession(
            id: expectedId,
            name: savedProfile.name,
            email: savedProfile.email,
            phone: savedProfile.phone,
            role: savedProfile.role,
            propertySummary: savedProfile.propertySummary,
            avatarUrl: savedProfile.avatarUrl,
            cityArea: savedProfile.cityArea,
            address: savedProfile.address,
          )
        : _selectedRole == UserRole.buyer
        ? UserSession(
            id: expectedId,
            name: email == _demoBuyerEmail
                ? 'Rian Pratama'
                : _displayNameFromEmail(email),
            email: email,
            phone: email == _demoBuyerEmail ? '081234567890' : '',
            role: UserRole.buyer,
          )
        : UserSession(
            id: expectedId,
            name: email == _demoOwnerEmail
                ? 'H. Somad Al-Bantani'
                : _displayNameFromEmail(email),
            email: email,
            phone: email == _demoOwnerEmail ? '081289123456' : '',
            role: UserRole.owner,
            propertySummary: email == _demoOwnerEmail
                ? 'Pemilik 4 Pintu Petakan • Gang Mawar'
                : 'Pemilik Kontrakan • $email',
          );

    MockData.saveSession(session);
    widget.onLoginSuccess(session);
  }

  String _displayNameFromEmail(String email) {
    final local = email.split('@').first;
    if (local.isEmpty) return 'Pengguna KontrakanKita';
    return local[0].toUpperCase() + local.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final isBuyer = _selectedRole == UserRole.buyer;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Brand Identity
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.home_work_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KontrakanKita',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          'Portal Login Terpisah Pembeli & Pemilik',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Role Portal Switcher
              const Text(
                'Pilih Sesi Login',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border, width: 1),
                ),
                child: Row(
                  children: [
                    _buildRoleTab(
                      role: UserRole.buyer,
                      label: 'Pembeli / Penyewa',
                      icon: Icons.person_search_outlined,
                    ),
                    _buildRoleTab(
                      role: UserRole.owner,
                      label: 'Pemilik Kontrakan',
                      icon: Icons.storefront_outlined,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Auth Form Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: AppTheme.cardDecoration,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isBuyer
                                    ? AppTheme.primarySubtle
                                    : AppTheme.statusSkyBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isBuyer
                                      ? AppTheme.primaryBorder
                                      : AppTheme.statusSkyBorder,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isBuyer
                                        ? Icons.verified_user_outlined
                                        : Icons.admin_panel_settings_outlined,
                                    size: 14,
                                    color: isBuyer
                                        ? AppTheme.primaryDark
                                        : AppTheme.statusSkyText,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      isBuyer
                                          ? 'Sesi Khusus Pembeli'
                                          : 'Sesi Khusus Pemilik',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isBuyer
                                            ? AppTheme.primaryDark
                                            : AppTheme.statusSkyText,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _toggleRegisterMode(!_isRegisterMode),
                            child: Text(
                              _isRegisterMode ? 'Sudah punya akun?' : 'Daftar Akun',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _isRegisterMode
                            ? (isBuyer
                                ? 'Buat akun pembeli baru untuk mencari & memesan kontrakan.'
                                : 'Buat akun pemilik baru untuk mengelola unit kontrakan Anda.')
                            : (isBuyer
                                ? 'Masuk untuk cari kontrakan, cek lokasi unit, & atur jadwal survei.'
                                : 'Masuk untuk kelola ketersediaan unit & permintaan survei masuk.'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (_isRegisterMode) ...[
                        const Text(
                          'Nama Lengkap',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: Budi Santoso',
                            prefixIcon: Icon(
                              Icons.person_outline,
                              size: 18,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          validator: (val) {
                            if (!_isRegisterMode) return null;
                            if ((val?.trim() ?? '').length < 3) {
                              return 'Nama minimal 3 karakter';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No. WhatsApp',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: 081234567890',
                            prefixIcon: Icon(
                              Icons.phone_outlined,
                              size: 18,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          validator: (val) {
                            if (!_isRegisterMode) return null;
                            if ((val?.trim() ?? '').length < 9) {
                              return 'Nomor WhatsApp tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                      ],

                      const Text(
                        'Email Akun',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          hintText: isBuyer ? _demoBuyerEmail : _demoOwnerEmail,
                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            size: 18,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        validator: (val) {
                          final v = val?.trim() ?? '';
                          if (v.isEmpty) return 'Email wajib diisi';
                          if (!v.contains('@')) return 'Format email tidak valid';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      const Text(
                        'Kata Sandi',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          hintText: 'Masukkan kata sandi',
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                            size: 18,
                            color: AppTheme.textSecondary,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 18,
                              color: AppTheme.textSecondary,
                            ),
                            onPressed: () {
                              setState(() => _obscurePassword = !_obscurePassword);
                            },
                          ),
                        ),
                        validator: (val) {
                          if ((val ?? '').length < 6) {
                            return 'Kata sandi minimal 6 karakter';
                          }
                          return null;
                        },
                      ),

                      if (!_isRegisterMode) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _showForgotPasswordDialog,
                            child: const Text(
                              'Lupa Kata Sandi?',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                      ],

                      if (_authError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.statusRedBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppTheme.statusRedBorder,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 16,
                                color: AppTheme.statusRedText,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _authError!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.statusRedText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submitAuth,
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _isRegisterMode
                                      ? (isBuyer
                                          ? 'Daftar & Masuk sebagai Pembeli'
                                          : 'Daftar & Masuk sebagai Pemilik')
                                      : (isBuyer
                                          ? 'Masuk sebagai Pembeli'
                                          : 'Masuk sebagai Pemilik'),
                                ),
                        ),
                      ),
                      if (!_isRegisterMode) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.flash_on_outlined, size: 16),
                            label: Text(
                              isBuyer
                                  ? 'Isi Akun Demo Pembeli'
                                  : 'Isi Akun Demo Pemilik',
                            ),
                            onPressed: _fillDemoCredentials,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Info akun demo terpisah
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border, width: 1),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Info Akun Demo (Sesi Terpisah):',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      '• Pembeli: $_demoBuyerEmail / $_demoBuyerPass',
                      style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '• Pemilik: $_demoOwnerEmail / $_demoOwnerPass',
                      style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showForgotPasswordDialog() {
    final emailCtrl = TextEditingController(text: _emailController.text.trim());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Reset Kata Sandi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan email akun Anda untuk menerima tautan reset kata sandi melalui Supabase Auth.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Akun',
                hintText: 'nama@email.com',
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
            onPressed: () async {
              final email = emailCtrl.text.trim();
              if (!email.contains('@')) return;
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(ctx);
              final err = await SupabaseService.resetPasswordForEmail(email);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    err ?? 'Tautan reset kata sandi telah dikirim ke $email.',
                  ),
                ),
              );
            },
            child: const Text('Kirim Link'),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleTab({
    required UserRole role,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => _selectRole(role),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isSelected
                ? Border.all(color: AppTheme.border, width: 1)
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? AppTheme.textPrimary : AppTheme.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
