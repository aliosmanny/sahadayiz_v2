import 'dart:ui'; // ImageFilter.blur için eklendi
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'lobby.dart';
import 'login_screen.dart';
import 'theme/app_theme.dart'; // EKLENDİ

class InvitationScreen extends StatefulWidget {
  final String lobbyId;

  const InvitationScreen({Key? key, required this.lobbyId}) : super(key: key);

  @override
  State<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends State<InvitationScreen> {
  bool _isLoading = false;

  Future<void> _showGuestNameDialog(User user) async {
    final TextEditingController nameController = TextEditingController();
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must enter a name
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: colors.cardBackground,
          title: Text('Hoş Geldin!', style: TextStyle(color: colors.primaryText)),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text('Sana nasıl hitap edelim?',
                    style: TextStyle(color: colors.secondaryText)),
                const SizedBox(height: 12),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  style: TextStyle(color: colors.primaryText),
                  decoration: InputDecoration(
                    hintText: 'Misafir Adı',
                    hintStyle: TextStyle(color: colors.secondaryText),
                    focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: colors.accent)),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Lobiye Katıl',
                  style: TextStyle(
                      color: colors.accent, fontWeight: FontWeight.bold)),
              onPressed: () async {
                final String guestName = nameController.text.trim();
                if (guestName.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Lütfen bir isim gir."),
                      backgroundColor: theme.colorScheme.error,
                    ),
                  );
                  return;
                }

                setState(() {
                  _isLoading = true;
                });

                try {
                  // Update Firebase auth profile
                  await user.updateProfile(displayName: guestName);

                  // Create user document in Firestore
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .set({
                    'username': guestName,
                    'skillLevel': 'Belirsiz', // Default value
                    'balance': 0, // Default value
                    'isGuest': true, // Flag to identify guest accounts
                  });

                  Navigator.of(context).pop(); // Dismiss dialog

                  // Navigate to Lobby
                  if (!mounted) return;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (context) =>
                            LobbyScreen(lobbyId: widget.lobbyId)),
                  );
                } catch (e) {
                  // handle error
                  setState(() {
                    _isLoading = false;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text("Katılım başarısız: $e"),
                      backgroundColor: theme.colorScheme.error));
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _joinAsGuest() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final userCredential = await FirebaseAuth.instance.signInAnonymously();
      // Stop the loading animation before showing the dialog
      setState(() {
        _isLoading = false;
      });

      if (userCredential.user != null) {
        if (!mounted) return;
        await _showGuestNameDialog(userCredential.user!);
      }
    } catch (e) {
      if (!mounted) return;
      final theme = Theme.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Misafir olarak katılım başarısız: $e"),
          backgroundColor: theme.colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => LoginScreen(lobbyId: widget.lobbyId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // EKLENDİ: Gerekli tema verilerini al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Scaffold(
      body: Container(
        // DÜZELTME: BoxDecoration'daki 'const' kaldırıldı
        decoration: BoxDecoration(
          image: DecorationImage( // DÜZELTME: 'const' kaldırıldı
            image: const AssetImage("assets/images/davet.png"), // Bu 'const' kalabilir
            fit: BoxFit.cover,
            // GÜNCELLENDİ: Temaya duyarlı karartma
            colorFilter: ColorFilter.mode( // DÜZELTME: 'const' kaldırıldı
                theme.brightness == Brightness.dark ? Colors.black38 : Colors.black12,
                BlendMode.darken
            ),
          ),
          // GÜNCELLENDİ: Arka plan rengi de temadan gelsin
          color: colors.background,
        ),
        child: Center(
          child: _isLoading
          // Yükleme durumunda Lottie animasyonunu göster
              ? Center(
            child: Lottie.asset(
              'assets/images/ball.json', // Doğru animasyon dosyası
              width: 250,
              height: 250,
            ),
          )
          // Yükleme durumu değilse normal kartı göster
              : ClipRRect(
            borderRadius: BorderRadius.circular(20.0),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
              child: Container(
                width: MediaQuery.of(context).size.width * 0.9,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24.0, vertical: 32.0),
                decoration: BoxDecoration(
                  // GÜNCELLENDİ: Arka plan bulanıklığı için temadan renk
                  color: theme.brightness == Brightness.dark
                      ? colors.cardBackground.withOpacity(0.4)
                      : colors.background.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(20.0),
                  border: Border.all(
                    // GÜNCELLENDİ
                    color: colors.primaryText.withOpacity(0.2),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CircleAvatar(
                      radius: 45,
                      backgroundColor:
                      colors.accent.withOpacity(0.15), // GÜNCELLENDİ
                      child: Icon(
                        Icons.sports_soccer,
                        color: colors.accent, // GÜNCELLENDİ
                        size: 50,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "Lobiye Davet Edildin!",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.exo2(
                        color: colors.primaryText, // GÜNCELLENDİ
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        shadows: const [
                          Shadow(blurRadius: 8.0, color: Colors.black54)
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Katılmak için bir yöntem seçin.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        color: colors.secondaryText, // GÜNCELLENDİ
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton.icon(
                      onPressed: _navigateToLogin,
                      icon: const Icon(Icons.login, size: 20),
                      label: const Text("Giriş Yap ve Katıl"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.accent, // GÜNCELLENDİ
                        foregroundColor: colors.avatarBg, // GÜNCELLENDİ
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _joinAsGuest,
                      icon: const Icon(Icons.person_outline, size: 20),
                      label: const Text("Misafir Olarak Katıl"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.accent, // GÜNCELLENDİ
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(
                          color: colors.accent, // GÜNCELLENDİ
                          width: 2,
                        ),
                        textStyle: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}