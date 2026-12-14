import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/auth_service.dart';

/// Modal login bertema gelap dengan aksen kuning keemasan.
/// Mengembalikan [AuthUser] lewat Navigator.pop saat login berhasil.
class LoginDialog extends StatefulWidget {
  const LoginDialog({super.key});

  @override
  State<LoginDialog> createState() => _LoginDialogState();
}

class _LoginDialogState extends State<LoginDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();

  bool _isRegister = false;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  /// Detail teknis error (hanya ditampilkan di mode development).
  String? _errorDetails;
  String? _successMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  }

  void _toggleMode() {
    if (_loading) return;
    setState(() {
      _isRegister = !_isRegister;
      _errorMessage = null;
      _errorDetails = null;
      _successMessage = null;
      _obscurePassword = true;
      _obscureConfirmPassword = true;
      _nameController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();
    });
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (_isRegister) {
      await _submitRegister();
    } else {
      await _submitLogin();
    }
  }

  Future<void> _submitLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _successMessage = null;
        _errorDetails = null;
        _errorMessage = 'Email dan password wajib diisi.';
      });
      return;
    }

    if (!_isValidEmail(email)) {
      setState(() {
        _successMessage = null;
        _errorDetails = null;
        _errorMessage = 'Format email tidak valid.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
      _errorDetails = null;
      _successMessage = null;
    });

    final result = await AuthService.login(email: email, password: password);
    if (!mounted) return;

    if (result.success && result.user != null) {
      setState(() {
        _loading = false;
        _errorDetails = null;
        _successMessage = result.message;
      });
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      Navigator.of(context).pop(result.user);
    } else {
      setState(() {
        _loading = false;
        _errorMessage = result.message;
        _errorDetails = result.details;
      });
    }
  }

  Future<void> _submitRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    String? error;
    if (name.isEmpty) {
      error = 'Nama lengkap wajib diisi.';
    } else if (email.isEmpty) {
      error = 'Email wajib diisi.';
    } else if (!_isValidEmail(email)) {
      error = 'Format email tidak valid.';
    } else if (password.isEmpty) {
      error = 'Password wajib diisi.';
    } else if (password.length < 6) {
      error = 'Password minimal 6 karakter.';
    } else if (confirmPassword.isEmpty) {
      error = 'Konfirmasi password wajib diisi.';
    } else if (password != confirmPassword) {
      error = 'Password dan konfirmasi password tidak sama.';
    }

    if (error != null) {
      setState(() {
        _successMessage = null;
        _errorDetails = null;
        _errorMessage = error;
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
      _errorDetails = null;
      _successMessage = null;
    });

    final result = await AuthService.register(
      username: name,
      email: email,
      password: password,
      confirmPassword: confirmPassword,
    );
    if (!mounted) return;

    if (result.success && result.user != null) {
      setState(() {
        _loading = false;
        _errorDetails = null;
        _successMessage = result.message;
      });
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      Navigator.of(context).pop(result.user);
    } else {
      setState(() {
        _loading = false;
        _errorMessage = result.message;
        _errorDetails = result.details;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            color: kDark,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: kGold.withValues(alpha: 0.55)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isRegister ? 'Daftar akun baru' : 'Masuk ke akunmu',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isRegister
                              ? 'Buat akun member SoleVault untuk belanja lebih cepat dan dapat promo.'
                              : 'Kelola pesanan dan nikmati promo khusus member SoleVault.',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_isRegister) ...[
                          TextField(
                            controller: _nameController,
                            enabled: !_loading,
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) => _emailFocus.requestFocus(),
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputDecoration(
                              label: 'Nama Lengkap',
                              hint: 'Nama kamu',
                              icon: Icons.person_outline,
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextField(
                          controller: _emailController,
                          focusNode: _emailFocus,
                          enabled: !_loading,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => _passwordFocus.requestFocus(),
                          style: const TextStyle(color: Colors.white),
                          decoration: _inputDecoration(
                            label: 'Email',
                            hint: 'nama@email.com',
                            icon: Icons.mail_outline,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          enabled: !_loading,
                          obscureText: _obscurePassword,
                          textInputAction: _isRegister
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onSubmitted: (_) => _isRegister
                              ? _confirmPasswordFocus.requestFocus()
                              : _submit(),
                          style: const TextStyle(color: Colors.white),
                          decoration:
                              _inputDecoration(
                                label: 'Password',
                                hint: _isRegister
                                    ? 'Minimal 6 karakter'
                                    : 'Masukkan password',
                                icon: Icons.lock_outline,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Tampilkan password'
                                      : 'Sembunyikan password',
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: Colors.white54,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                              ),
                        ),
                        if (_isRegister) ...[
                          const SizedBox(height: 14),
                          TextField(
                            controller: _confirmPasswordController,
                            focusNode: _confirmPasswordFocus,
                            enabled: !_loading,
                            obscureText: _obscureConfirmPassword,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            style: const TextStyle(color: Colors.white),
                            decoration:
                                _inputDecoration(
                                  label: 'Konfirmasi Password',
                                  hint: 'Ulangi password',
                                  icon: Icons.lock_reset,
                                ).copyWith(
                                  suffixIcon: IconButton(
                                    tooltip: _obscureConfirmPassword
                                        ? 'Tampilkan konfirmasi password'
                                        : 'Sembunyikan konfirmasi password',
                                    icon: Icon(
                                      _obscureConfirmPassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: Colors.white54,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscureConfirmPassword =
                                          !_obscureConfirmPassword,
                                    ),
                                  ),
                                ),
                          ),
                        ],
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 14),
                          _messageBox(
                            text: _errorMessage!,
                            color: const Color(0xFFFF6B6B),
                            icon: Icons.error_outline,
                          ),
                        ],
                        if (kDebugMode && _errorDetails != null) ...[
                          const SizedBox(height: 8),
                          _detailBox(_errorDetails!),
                        ],
                        if (_successMessage != null) ...[
                          const SizedBox(height: 14),
                          _messageBox(
                            text: _successMessage!,
                            color: const Color(0xFF5BD68A),
                            icon: Icons.check_circle_outline,
                          ),
                        ],
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kGold,
                              foregroundColor: kDark,
                              disabledBackgroundColor: kGold.withValues(
                                alpha: 0.4,
                              ),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: _loading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: kDark,
                                    ),
                                  )
                                : Text(
                                    _isRegister ? 'Daftar' : 'Masuk',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                        ),
                        if (!_isRegister) ...[
                          const SizedBox(height: 14),
                          Text(
                            'Akun demo: demo@solevault.id / password123',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.35),
                              fontSize: 11,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: _loading ? null : _toggleMode,
                          style: TextButton.styleFrom(
                            foregroundColor: kGold,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          child: Text.rich(
                            TextSpan(
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12.5,
                              ),
                              children: [
                                TextSpan(
                                  text: _isRegister
                                      ? 'Sudah punya akun? '
                                      : 'Belum punya akun? ',
                                ),
                                TextSpan(
                                  text: _isRegister
                                      ? 'Masuk di sini'
                                      : 'Daftar sekarang',
                                  style: const TextStyle(
                                    color: kGold,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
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

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2A2E33), kDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(bottom: BorderSide(color: kDarkBorder)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kGold.withValues(alpha: 0.5)),
            ),
            child: const Icon(Icons.bolt, color: kGold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SOLEVAULT',
                  style: TextStyle(
                    color: kGold,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                Text(
                  _isRegister ? 'Buat Akun Member' : 'Member Sign In',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tutup',
            onPressed: _loading ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: kGold),
      hintStyle: const TextStyle(color: Colors.white30),
      prefixIcon: Icon(icon, color: kGold),
      filled: true,
      fillColor: kDarkSurface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kDarkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kGold, width: 1.6),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kDarkBorder),
      ),
    );
  }

  /// Detail teknis singkat untuk debugging (hanya muncul di mode development).
  Widget _detailBox(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: kDarkSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: kDarkBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.terminal, color: Colors.white38, size: 15),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText(
              text,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
                height: 1.4,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageBox({
    required String text,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}
