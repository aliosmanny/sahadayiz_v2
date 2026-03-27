import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lottie/lottie.dart';
import 'profile_screen.dart';
import 'theme/app_theme.dart'; // EKLENDİ (Göreli yol)

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _loading = false;
  bool _showAnimation = false;
  String? _error;

  // SİLİNDİ: Modern Renk Paleti bloğu
  // static const Color deepGreen = Color(0xFF1A1D29);
  // ...

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();
    String confirm = _confirmPasswordController.text.trim();

    if (email.isEmpty || password.isEmpty || confirm.isEmpty) {
      _showSnackBar("Lütfen tüm alanları doldurun", isError: true);
      return;
    }

    if (password != confirm) {
      _showSnackBar("Şifreler eşleşmiyor!", isError: true);
      return;
    }

    if (password.length < 6) {
      _showSnackBar("Şifre en az 6 karakter olmalı", isError: true);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _showAnimation = true; // Start animation immediately
    });

    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Firestore'a temel kullanıcı bilgisi yaz
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Kayıt sonrası profil ekranına yönlendir
      if (mounted) {
        await Future.delayed(const Duration(seconds: 3));
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ProfileScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _error = e.message;
      });
      _showSnackBar(e.message ?? "Kayıt başarısız", isError: true);
    } catch (e) {
      _showSnackBar("Beklenmeyen hata: $e", isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _showAnimation = false;
        });
      }
    }
  }

  // GÜNCELLENDİ: Artık context'ten theme ve colors alıyor
  void _showSnackBar(String message, {required bool isError}) {
    // build metodu dışından context'e erişmek için (bu state'in bir parçası)
    if (!mounted) return;
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            // GÜNCELLENDİ: Hata ise 'onError', değilse 'avatarBg'
              color: isError ? theme.colorScheme.onError : colors.avatarBg
          ),
        ),
        // GÜNCELLENDİ: Hata ise 'error', değilse 'accent'
        backgroundColor: isError ? theme.colorScheme.error : colors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // EKLENDİ: Gerekli tema verilerini al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors.background, colors.secondaryBackground], // GÜNCELLENDİ
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Custom AppBar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.arrow_back_ios_new,
                            color: colors.accent, // GÜNCELLENDİ
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "KAYIT OL",
                          style: TextStyle(
                            color: colors.accent, // GÜNCELLENDİ
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Content
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 32.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // İkon
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    colors.accent.withOpacity(0.12), // GÜNCELLENDİ
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              child: Icon(
                                Icons.person_add_outlined,
                                color: colors.accent, // GÜNCELLENDİ
                                size: 56,
                                shadows: [
                                  Shadow(
                                    blurRadius: 12,
                                    color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            Text(
                              'Takıma katıl!',
                              style: TextStyle(
                                color: colors.secondaryText, // GÜNCELLENDİ
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 40),

                            // E-posta Field
                            _buildTextField( // GÜNCELLENDİ
                              colors: colors,
                              theme: theme,
                              controller: _emailController,
                              label: "E-posta",
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 20),

                            // Şifre Field
                            _buildTextField( // GÜNCELLENDİ
                              colors: colors,
                              theme: theme,
                              controller: _passwordController,
                              label: "Şifre",
                              icon: Icons.lock_outline,
                              obscureText: _obscurePassword,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                  color: colors.secondaryText, // GÜNCELLENDİ
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Şifre Tekrar Field
                            _buildTextField( // GÜNCELLENDİ
                              colors: colors,
                              theme: theme,
                              controller: _confirmPasswordController,
                              label: "Şifre (Tekrar)",
                              icon: Icons.lock_clock_outlined,
                              obscureText: _obscureConfirmPassword,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                                  color: colors.secondaryText, // GÜNCELLENDİ
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureConfirmPassword = !_obscureConfirmPassword;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Bilgi Mesajı
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4.0),
                              child: Text(
                                "Şifren en az 6 karakter içermelidir",
                                style: TextStyle(
                                  color: colors.secondaryText, // GÜNCELLENDİ
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),

                            // Kayıt Ol Butonu
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: colors.accent.withOpacity(0.25), // GÜNCELLENDİ
                                    blurRadius: 15,
                                    spreadRadius: 0,
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: _loading ? null : _register,
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 56),
                                  backgroundColor: colors.accent, // GÜNCELLENDİ
                                  foregroundColor: colors.avatarBg, // GÜNCELLENDİ
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: _loading
                                    ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: colors.avatarBg), // GÜNCELLENDİ
                                )
                                    : const Text(
                                  "KAYIT OL",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Giriş Yap Linki
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Zaten hesabın var mı? ",
                                  style: TextStyle(
                                    color: colors.secondaryText, // GÜNCELLENDİ
                                    fontSize: 15,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                  },
                                  child: Text(
                                    "Giriş Yap",
                                    style: TextStyle(
                                      color: colors.accent, // GÜNCELLENDİ
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      shadows: [
                                        Shadow(
                                          blurRadius: 10,
                                          color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            if (_error != null) ...[
                              const SizedBox(height: 8),
                              Text(_error!, style: TextStyle(color: theme.colorScheme.error)), // GÜNCELLENDİ
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showAnimation)
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Container(
                color: Colors.black.withOpacity(0.5),
                child: Center(
                  child: Lottie.asset(
                    'assets/images/Footballer.json',
                    width: 200,
                    height: 200,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildTextField({
    required AppColors colors,
    required ThemeData theme,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            // GÜNCELLENDİ: Temaya duyarlı gölge
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.3)
                : Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: TextStyle(
          color: colors.primaryText, // GÜNCELLENDİ
          fontSize: 16,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: colors.secondaryText, // GÜNCELLENDİ
            fontSize: 14,
          ),
          prefixIcon: Icon(icon, color: colors.accent.withOpacity(0.7)), // GÜNCELLENDİ
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: colors.cardBackground, // GÜNCELLENDİ
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: colors.primaryText.withOpacity(0.1), // GÜNCELLENDİ
              width: 1.5,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: colors.accent.withOpacity(0.5), // GÜNCELLENDİ
              width: 2,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
        ),
      ),
    );
  }
}