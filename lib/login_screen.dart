import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lottie/lottie.dart';
import 'package:sahadayiz2/lobby.dart'; // Proje adın 'sahadayiz2' ise bu import doğru
import 'register_screen.dart';
import 'main_screen.dart';
import 'admin.dart';
import 'tutorial.dart';
import 'tutorial_admin.dart';
import 'theme/app_theme.dart'; // EKLENDİ (Göreli yol)

class LoginScreen extends StatefulWidget {
  final String? lobbyId;

  const LoginScreen({super.key, this.lobbyId});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  bool _showAnimation = false;
  bool _rememberMe = false;
  String? _error;

  final _storage = const FlutterSecureStorage();

  // SİLİNDİ: Modern Renk Paleti bloğu
  // static const Color deepGreen = Color(0xFF1A1D29);
  // ...

  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _autoLogin();
  }

  Future<void> _autoLogin() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final bool? rememberMe = prefs.getBool('rememberMe');

    if (rememberMe == true) {
      setState(() {
        _loading = true;
        _showAnimation = true;
      });
      final email = await _storage.read(key: 'email');
      final password = await _storage.read(key: 'password');

      if (email != null && password != null) {
        try {
          await _auth.signInWithEmailAndPassword(email: email, password: password);
          if (mounted) {
            final uid = _auth.currentUser?.uid;
            bool tutorialSeen = false;
            if (uid != null) {
              tutorialSeen = prefs.getBool('tutorial_seen_$uid') ?? false;
            }
            if (!tutorialSeen) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const TutorialScreen()),
              );
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const MainScreen()),
              );
            }
          }
        } on FirebaseAuthException {
          // Auto-login failed, clear credentials
          await _storage.deleteAll();
          await prefs.setBool('rememberMe', false);
          setState(() {
            _loading = false;
            _showAnimation = false;
          });
        }
      } else {
        setState(() {
          _loading = false;
          _showAnimation = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar("Lütfen tüm alanları doldurun", isError: true);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _showAnimation = true; // Start animation immediately
    });

    try {
      // ... (Admin/Venue logic'i aynı kalır)
      final int? passwordAsNumber = int.tryParse(password);
      QuerySnapshot? venueAdminQuery;

      if (passwordAsNumber != null) {
        venueAdminQuery = await FirebaseFirestore.instance
            .collection('venues')
            .where('admin', isEqualTo: email)
            .where('password', isEqualTo: passwordAsNumber)
            .limit(1)
            .get();
      }

      if (venueAdminQuery != null && venueAdminQuery.docs.isNotEmpty) {
        // ... (Admin yönlendirmesi)
        final venueDoc = venueAdminQuery.docs.first;
        if (mounted) {
          await Future.delayed(const Duration(milliseconds: 1500));
          final prefs = await SharedPreferences.getInstance();
          final tutorialSeen = prefs.getBool('admin_tutorial_seen_$email') ?? false;
          
          if (!tutorialSeen) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => TutorialAdminScreen(venueId: venueDoc.id),
              ),
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => AdminScreen(venueId: venueDoc.id),
              ),
            );
          }
        }
        return;
      }

      // ... (Regular user login logic'i aynı)
      await _auth.signInWithEmailAndPassword(email: email, password: password);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (_rememberMe) {
        await _storage.write(key: 'email', value: email);
        await _storage.write(key: 'password', value: password);
        await prefs.setBool('rememberMe', true);
      } else {
        await _storage.deleteAll();
        await prefs.setBool('rememberMe', false);
      }

      if (mounted) {
        await Future.delayed(const Duration(milliseconds: 1500));
        final uid = _auth.currentUser?.uid;
        bool tutorialSeen = false;
        if (uid != null) {
          tutorialSeen = prefs.getBool('tutorial_seen_$uid') ?? false;
        }

        // ... (Yönlendirme logic'i aynı)
        if (widget.lobbyId != null) {
          if (!tutorialSeen) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => TutorialScreen(lobbyId: widget.lobbyId!),
              ),
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => LobbyScreen(lobbyId: widget.lobbyId!),
              ),
            );
          }
        } else {
          if (!tutorialSeen) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const TutorialScreen()),
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const MainScreen()),
            );
          }
        }
      }
    } on FirebaseAuthException {
      setState(() {
        _error = "Hatalı e-posta veya şifre.";
      });
      _showSnackBar("Hatalı e-posta veya şifre.", isError: true);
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
    if (!mounted) return;
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            // GÜNCELLENDİ
            color: isError ? theme.colorScheme.onError : colors.avatarBg,
          ),
        ),
        // GÜNCELLENDİ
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
            decoration: BoxDecoration( // GÜNCELLENDİ
              gradient: LinearGradient(
                colors: [colors.background, colors.secondaryBackground],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo/Icon
                      Container(
                        padding: const EdgeInsets.all(20),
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
                          Icons.sports_soccer,
                          color: colors.accent, // GÜNCELLENDİ
                          size: 64,
                          shadows: [
                            Shadow(
                              blurRadius: 18,
                              color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Başlık
                      Text(
                        "SAHADAYIZ",
                        style: TextStyle(
                          color: colors.accent, // GÜNCELLENDİ
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.5,
                          shadows: [
                            Shadow(
                              blurRadius: 12,
                              color: colors.accent.withOpacity(0.4), // GÜNCELLENDİ
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Hoş geldin!',
                        style: TextStyle(
                          color: colors.primaryText.withOpacity(0.8), // GÜNCELLENDİ
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 48),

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
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: colors.secondaryText, // GÜNCELLENDİ
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      CheckboxListTile(
                        title: Text("Beni Hatırla", style: TextStyle(color: colors.primaryText)),
                        value: _rememberMe,
                        onChanged: (newValue) {
                          setState(() {
                            _rememberMe = newValue!;
                          });
                        },
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        activeColor: colors.accent,
                        checkColor: colors.avatarBg,
                      ),

                      // Şifremi Unuttum
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            final email = _emailController.text.trim();
                            if (email.isEmpty) {
                              _showSnackBar(
                                  "Lütfen şifre sıfırlamak için e-posta girin",
                                  isError: true);
                              return;
                            }
                            _sendPasswordReset(email);
                          },
                          child: Text(
                            "Şifremi Unuttum",
                            style: TextStyle(
                              color: colors.secondaryText, // GÜNCELLENDİ
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Giriş Yap Butonu
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: colors.accent.withOpacity(0.25), // GÜNCELLENDİ
                              blurRadius: 18,
                              spreadRadius: 0,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _loading ? null : _login,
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
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: colors.avatarBg)) // GÜNCELLENDİ
                              : const Text(
                            "GİRİŞ YAP",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Kayıt Ol Linki
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Hesabın yok mu? ",
                            style: TextStyle(
                              color: colors.secondaryText, // GÜNCELLENDİ
                              fontSize: 15,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                PageRouteBuilder(
                                  pageBuilder: (context, animation,
                                      secondaryAnimation) =>
                                  const RegisterScreen(),
                                  transitionsBuilder: (context, animation,
                                      secondaryAnimation, child) {
                                    return FadeTransition(
                                        opacity: animation, child: child);
                                  },
                                ),
                              );
                            },
                            child: Text(
                              "Kayıt Ol",
                              style: TextStyle(
                                color: colors.accent, // GÜNCELLENDİ
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                shadows: [
                                  Shadow(
                                    blurRadius: 8,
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
                        Text(_error!,
                            style: TextStyle(color: theme.colorScheme.error)), // GÜNCELLENDİ
                      ],
                    ],
                  ),
                ),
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
                    'assets/images/loading.json',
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

  Future<void> _sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      _showSnackBar("Şifre sıfırlama e-posta olarak gönderildi.",
          isError: false);
    } on FirebaseAuthException catch (e) {
      _showSnackBar(e.message ?? "Şifre sıfırlama başarısız", isError: true);
    } catch (e) {
      _showSnackBar("Hata: $e", isError: true);
    }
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