import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'profile_screen.dart';
import 'settings.dart';
import 'login_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_notifier.dart';

// ... (formatTimestamp vb. yardımcı fonksiyonlar aynı kalır) ...
String _twoDigits(int n) => n.toString().padLeft(2, '0');
String _monthName(int m) {
  const months = [
    'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'
  ];
  return months[(m - 1).clamp(0, 11)];
}
String formatTimestamp(dynamic ts) {
  try {
    if (ts == null) return '—';
    DateTime dt;
    if (ts is Timestamp) dt = ts.toDate();
    else if (ts is DateTime) dt = ts;
    else if (ts is String) return ts;
    else return ts.toString();
    final local = dt.toLocal();
    return '${_twoDigits(local.day)} ${_monthName(local.month)} ${local.year} ${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
  } catch (e) {
    return ts.toString();
  }
}


class Profile2Screen extends StatefulWidget {
  const Profile2Screen({super.key});

  @override
  State<Profile2Screen> createState() => _Profile2ScreenState();
}

class _Profile2ScreenState extends State<Profile2Screen> {
  // SİLİNDİ: Renkler
  final user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    // EKLENDİ: Tema verileri
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    if (user == null) {
      // ... (Giriş yapılmamış ekranı - temaya uyumlu)
      return Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Center(
            child: Text(
              "Giriş yapılmamış. Lütfen giriş yapın.",
              style: TextStyle(color: colors.primaryText, fontSize: 16),
            ),
          ),
        ),
      );
    }

    final docStream = FirebaseFirestore.instance.collection('users').doc(user!.uid).snapshots();

    return Scaffold(
      extendBodyBehindAppBar: true,

      // GÜNCELLENEN BÖLÜM BURASI
      appBar: AppBar(
        title: Text(
          "Profil",
          style: TextStyle(
            color: colors.accent,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,

        // GÜNCELLENDİ: 'leading' artık iki butonlu bir 'Row'
        leadingWidth: 120, // İki butona yer açmak için genişliği artır
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Orijinal "Ayarlar" Butonu
            IconButton(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfileScreen()));
              },
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.settings_outlined,
                  color: colors.accent,
                  size: 22,
                ),
              ),
              tooltip: "Ayarlar",
            ),

            // 2. YENİ "Tema Değiştirme" Butonu
            IconButton(
              onPressed: () {
                // Temayı değiştir
                final newMode = theme.brightness == Brightness.dark
                    ? ThemeMode.light
                    : ThemeMode.dark;
                themeNotifier.setThemeMode(newMode);
              },
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  theme.brightness == Brightness.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  color: colors.accent,
                  size: 22,
                ),
              ),
              tooltip: "Temayı Değiştir",
            ),
          ],
        ),

        // SİLİNDİ: 'actions' bloğu buradan kaldırıldı
        // actions: [ ... ],
      ),
      // --- APPBAR GÜNCELLEMESİ BİTTİ ---

      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colors.background, colors.secondaryBackground.withOpacity(0.8)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: docStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator(color: colors.accent));
            }
            if (snapshot.hasError) {
              return Center(child: Text("Bir hata oluştu: ${snapshot.error}", style: TextStyle(color: colors.primaryText)));
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              // ... (Profil bulunamadı ekranı - temaya uyumlu)
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.info_outline, color: colors.accent, size: 48),
                    const SizedBox(height: 12),
                    Text("Profil verisi bulunamadı.", style: TextStyle(color: colors.primaryText)),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfileScreen())),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.accent,
                        foregroundColor: colors.avatarBg,
                      ),
                      child: const Text("Profil Oluştur / Düzenle"),
                    )
                  ],
                ),
              );
            }

            final data = snapshot.data!.data()!;

            // --- Veri Okuma (Düzeltilmiş Hali) ---
            final username = (data['username'] ?? user!.displayName ?? 'İsimsiz').toString();
            final bio = (data['bio'] ?? '').toString();
            final phone = (data['phone'] ?? '').toString();
            final email = (data['email'] ?? user!.email ?? '').toString();
            final dominantFoot = (data['dominantFoot'] ?? 'Belirtilmemiş').toString();
            final heardFrom = data['heardFrom']?.toString() ?? 'Belirtilmemiş';
            final downloadReason = data['downloadReason']?.toString() ?? 'Belirtilmemiş';

            int skillLevel = 0;
            try {
              final sl = data['skillLevel'];
              if (sl is int) skillLevel = sl;
              else if (sl is double) skillLevel = sl.toInt();
              else skillLevel = int.tryParse(sl.toString()) ?? 0;
            } catch (_) {}

            double userRating = (data['rating'] ?? 0.0).toDouble();
            int userRatingCount = (data['ratingCount'] ?? 0).toInt();


            final positions = <String>[];
            try {
              final raw = data['positions'];
              if (raw is List) positions.addAll(raw.map((e) => e.toString()));
            } catch (_) {}

            final styles = <String>[];
            try {
              final raw = data['playingStyles'] ?? data['playing_styles'] ?? data['playing_style'];
              if (raw is List) styles.addAll(raw.map((e) => e.toString()));
            } catch (_) {}

            final createdAt = data['createdAt'];
            final updatedAt = data['updatedAt'];
            // --- Veri Okuma Bitti ---

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 110, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // --- Avatar + İsim (Temaya Uyumlu) ---
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.accent, width: 3),
                      boxShadow: [BoxShadow(color: colors.accent.withOpacity(0.3), blurRadius: 18, spreadRadius: 2)],
                    ),
                    child: CircleAvatar(
                      radius: 56,
                      backgroundColor: colors.cardBackground,
                      child: Text(
                        username.isNotEmpty ? username[0].toUpperCase() : '?',
                        style: TextStyle(fontSize: 48, color: colors.accent, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    username,
                    style: TextStyle(color: colors.accent, fontSize: 28, fontWeight: FontWeight.w900, shadows: [
                      Shadow(blurRadius: 10, color: colors.accent.withOpacity(0.3))
                    ]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    bio.isNotEmpty ? bio : 'Biyografi belirtilmemiş.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.primaryText.withOpacity(0.8), fontSize: 14, height: 1.6),
                  ),
                  const SizedBox(height: 22),

                  // --- İletişim & Meta Kartı (Temaya Uyumlu) ---
                  Row(
                    children: [
                      Expanded(child: _infoCard(colors, theme,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _infoRow(colors, Icons.email_outlined, "E-posta", email),
                            const SizedBox(height: 8),
                            _infoRow(colors, Icons.phone, "Telefon", phone.isNotEmpty ? phone : 'Belirtilmemiş'),
                            const SizedBox(height: 8),
                            _infoRow(colors, Icons.access_time, "Oluşturulma", formatTimestamp(createdAt)),
                            const SizedBox(height: 6),
                            _infoRow(colors, Icons.update, "Güncellendi", formatTimestamp(updatedAt)),
                          ],
                        ),
                      )),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // --- Futbol Bilgileri Kartı (Temaya Uyumlu) ---
                  _infoCard(colors, theme,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: colors.accent.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                            child: Icon(Icons.sports_soccer_outlined, color: colors.accent),
                          ),
                          const SizedBox(width: 12),
                          Text("Futbol Profili", style: TextStyle(color: colors.accent, fontSize: 18, fontWeight: FontWeight.w800)),
                        ]),
                        const SizedBox(height: 16),
                        // Beceri seviyesi
                        Row(
                          children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text("Beceri Seviyesi", style: TextStyle(color: colors.primaryText.withOpacity(0.8))),
                                const SizedBox(height: 8),
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox(
                                      height: 48,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: (skillLevel.clamp(0, 10)) / 10,
                                          backgroundColor: colors.primaryText.withOpacity(0.1),
                                          valueColor: AlwaysStoppedAnimation(colors.accent),
                                          minHeight: 12,
                                        ),
                                      ),
                                    ),
                                    Text("$skillLevel / 10", style: TextStyle(color: colors.avatarBg, fontWeight: FontWeight.w800)),
                                  ],
                                ),
                              ]),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text("Oyuncu Reytingi", style: TextStyle(color: colors.primaryText.withOpacity(0.8))),
                                const SizedBox(height: 8),
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox(
                                      height: 48,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: userRatingCount > 0 ? (userRating.clamp(0, 10)) / 10 : 0,
                                          backgroundColor: colors.primaryText.withOpacity(0.1),
                                          valueColor: AlwaysStoppedAnimation(colors.accent),
                                          minHeight: 12,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      userRatingCount > 0 ? "${userRating.toStringAsFixed(1)} / 10" : "N/A",
                                      style: TextStyle(color: colors.avatarBg, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                                if (userRatingCount > 0)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Center(
                                      child: Text(
                                        "($userRatingCount değerlendirme)",
                                        style: TextStyle(color: colors.secondaryText, fontSize: 10),
                                      ),
                                    ),
                                  ),
                              ]),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Divider(color: colors.primaryText.withOpacity(0.1)),
                        const SizedBox(height: 12),
                        // Mevkiler
                        Text("Mevkiler", style: TextStyle(color: colors.primaryText.withOpacity(0.8), fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        positions.isEmpty
                            ? Text("Belirtilmemiş", style: TextStyle(color: colors.primaryText.withOpacity(0.5)))
                            : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: positions.map((p) => _pill(colors, p)).toList(),
                        ),
                        const SizedBox(height: 14),
                        // Stiller
                        Text("Oyun Stili", style: TextStyle(color: colors.primaryText.withOpacity(0.8), fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        styles.isEmpty
                            ? Text("Belirtilmemiş", style: TextStyle(color: colors.primaryText.withOpacity(0.5)))
                            : Wrap(spacing: 8, runSpacing: 8, children: styles.map((s) => _pill(colors, s, color: Colors.amber)).toList()),
                        const SizedBox(height: 12),
                        Divider(color: colors.primaryText.withOpacity(0.1)),
                        const SizedBox(height: 8),
                        // Geri bildirim
                        _infoRow(colors, Icons.hearing_outlined, "Bizi nereden duydun?", heardFrom),
                        const SizedBox(height: 8),
                        _infoRow(colors, Icons.download_outlined, "İndirme nedeni", downloadReason),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Çıkış Butonu (Temaya Uyumlu) ---
                  _buildLogoutButton(context, colors, theme),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // --- Yardımcı Widget'lar (Temaya Uyumlu) ---
  Widget _infoCard(AppColors colors, ThemeData theme, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primaryText.withOpacity(0.1)),
        boxShadow: [BoxShadow(
            color: theme.brightness == Brightness.dark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 6)
        )],
      ),
      child: child,
    );
  }

  Widget _infoRow(AppColors colors, IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: colors.accent.withOpacity(0.8), size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(color: colors.secondaryText, fontWeight: FontWeight.w600, fontSize: 13))),
        const SizedBox(width: 8),
        Flexible(child: Text(value.isNotEmpty ? value : '—', style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.w700, fontSize: 13))),
      ],
    );
  }

  Widget _pill(AppColors colors, String text, {Color? color}) {
    final isAmber = color == Colors.amber;
    final bg = color ?? colors.accent;
    final fg = isAmber ? colors.background : colors.avatarBg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [BoxShadow(color: bg.withOpacity(0.25), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 13)),
    );
  }

  Widget _buildLogoutButton(BuildContext context, AppColors colors, ThemeData theme) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              backgroundColor: colors.cardBackground,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              title: Text("Çıkış Yap", style: TextStyle(color: colors.accent, fontWeight: FontWeight.w800)),
              content: Text("Hesaptan çıkış yapmak istiyor musunuz?", style: TextStyle(color: colors.primaryText.withOpacity(0.8))),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: Text("İptal", style: TextStyle(color: colors.primaryText.withOpacity(0.8)))),
                TextButton(onPressed: () => Navigator.pop(c, true), child: Text("Çıkış Yap", style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.bold))),
              ],
            ),
          );
          if (confirmed == true) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('rememberMe', false);
            final storage = const FlutterSecureStorage();
            await storage.deleteAll();
            await FirebaseAuth.instance.signOut();
            if (context.mounted) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                    (Route<dynamic> route) => false,
              );
            }
          }
        },
        icon: const Icon(Icons.logout_outlined),
        label: const Text("ÇIKIŞ YAP", style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.error,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          elevation: 0,
        ),
      ),
    );
  }
}