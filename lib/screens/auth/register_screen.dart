import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/user_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/searchable_major_dropdown.dart';
import '../main_navigation_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _nicknameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  String? _selectedMajor = 'Informatika';

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _nameError;
  String? _nicknameError;
  String? _emailError;
  String? _majorError;
  String? _passwordError;
  String? _confirmPasswordError;
  bool _isLoading = false;

  void _validateAndRegister() {
    setState(() {
      _nameError = null;
      _nicknameError = null;
      _emailError = null;
      _majorError = null;
      _passwordError = null;
      _confirmPasswordError = null;
    });

    final name = _nameController.text.trim();
    final nickname = _nicknameController.text.trim();
    final email = _emailController.text.trim();
    final major = _selectedMajor?.trim() ?? '';
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    bool hasError = false;

    if (name.isEmpty) {
      _nameError = 'Nama lengkap wajib diisi';
      hasError = true;
    }

    if (nickname.isEmpty) {
      _nicknameError = 'Nama panggilan wajib diisi';
      hasError = true;
    }

    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

    if (email.isEmpty) {
      _emailError = 'Email wajib diisi';
      hasError = true;
    } else if (!emailRegex.hasMatch(email)) {
      _emailError = 'Format email tidak valid (contoh: nama@email.com)';
      hasError = true;
    } else if (MockData().findAccount(email) != null) {
      _emailError = 'Email sudah terdaftar. Gunakan email lain atau login.';
      hasError = true;
    }

    if (major.isEmpty) {
      _majorError = 'Program studi wajib dipilih';
      hasError = true;
    }

    if (password.isEmpty) {
      _passwordError = 'Password wajib diisi';
      hasError = true;
    } else if (password.length < 8) {
      _passwordError = 'Minimal 8 karakter';
      hasError = true;
    }

    if (confirm != password) {
      _confirmPasswordError = 'Password tidak sama';
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    setState(() => _isLoading = true);
    Future.delayed(const Duration(milliseconds: 600), () async {
      if (!mounted) return;
      setState(() => _isLoading = false);

      final newUser = UserModel(
        id: 'u_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        nickname: nickname,
        email: email,
        major: major,
      );
      await MockData().registerUser(newUser, password);
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const MainNavigationScreen(showAccountCreatedToast: true),
        ),
        (route) => false,
      );
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Mahastudy',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const Text(
                'Buat akun',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Mulai perjalanan kuliah yang lebih teratur.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              CustomTextField(
                label: 'Nama Lengkap',
                hint: 'Contoh: Dinda Nathasya Putri',
                controller: _nameController,
                errorText: _nameError,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Nama Panggilan',
                hint: 'Contoh: Dinda',
                controller: _nicknameController,
                errorText: _nicknameError,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Email',
                hint: 'nama@email.com',
                controller: _emailController,
                errorText: _emailError,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),

              SearchableMajorDropdown(
                initialValue: _selectedMajor,
                errorText: _majorError,
                onSelected: (val) {
                  setState(() {
                    _selectedMajor = val;
                    if (val.trim().isNotEmpty) {
                      _majorError = null;
                    }
                  });
                },
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Password',
                hint: 'Minimal 8 karakter',
                controller: _passwordController,
                obscureText: _obscurePassword,
                errorText: _passwordError,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 20,
                    color: AppTheme.textMuted,
                  ),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Konfirmasi password',
                hint: 'Ulangi password',
                controller: _confirmPasswordController,
                obscureText: _obscureConfirm,
                errorText: _confirmPasswordError,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 20,
                    color: AppTheme.textMuted,
                  ),
                  onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
              const SizedBox(height: 26),
              PrimaryButton(
                text: 'Daftar',
                isLoading: _isLoading,
                onPressed: _validateAndRegister,
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text(
                  'Semua siap. Yuk, mulai bersama Mahastudy!',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Center(
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  child: RichText(
                    text: const TextSpan(
                      text: 'Sudah punya akun? ',
                      style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                      children: [
                        TextSpan(
                          text: 'Login',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
