import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'theme/app_theme.dart'; // EKLENDİ (Göreli yol)

class ShowProfileScreen extends StatelessWidget {
  final String userId;

  const ShowProfileScreen({super.key, required this.userId});

  // SİLİNDİ: Modern Renk Paleti bloğu
  // static const Color deepGreen = Color(0xFF1A1D29);
  // ...

  @override
  Widget build(BuildContext context) {
    // EKLENDİ: Gerekli tema verilerini al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'PROFİL',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            // Renk AppBar'ın 'iconTheme'sinden (aşağıda) geliyor
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        // GÜNCELLENDİ: Rengi temadan al
        iconTheme: IconThemeData(color: colors.accent),
        titleTextStyle: TextStyle(color: colors.primaryText, fontSize: 20), // Başlık rengini de ayarlayalım
      ),
      body: Container(
        decoration: BoxDecoration( // GÜNCELLENDİ
          gradient: LinearGradient(
            colors: [colors.background, colors.secondaryBackground],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(userId).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  color: colors.accent, // GÜNCELLENDİ
                  strokeWidth: 3,
                ),
              );
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return Center(
                child: Text(
                  'Kullanıcı bulunamadı.',
                  style: TextStyle(
                    color: colors.secondaryText, // GÜNCELLENDİ
                    fontSize: 16,
                  ),
                ),
              );
            }

            final userData = snapshot.data!.data() as Map<String, dynamic>;

            // ... (Veri parse etme logic'i aynı kalır)
            final username = (userData['username'] ?? 'İsimsiz').toString();
            final bio = (userData['bio'] ?? '').toString();
            final phone = (userData['phone'] ?? '').toString();
            final email = (userData['email'] ?? '').toString();
            final dominantFoot = (userData['dominantFoot'] ?? 'Belirtilmemiş').toString();
            int skillLevel = 0;
            try {
              final sl = userData['skillLevel'];
              if (sl is int) skillLevel = sl;
              else if (sl is double) skillLevel = sl.toInt();
              else skillLevel = int.tryParse(sl.toString()) ?? 0;
            } catch (_) {}
            final positions = <String>[];
            try {
              final raw = userData['positions'];
              if (raw is List) positions.addAll(raw.map((e) => e.toString()));
            } catch (_) {}
            final styles = <String>[];
            try {
              final raw = userData['playingStyles'] ?? userData['playing_styles'] ?? userData['playing_style']; // 'data' -> 'userData' olarak değiştirildi
              if (raw is List) {
                styles.addAll(raw.map((e) => e.toString()));
              } else if (raw != null) {
                styles.add(raw.toString());
              }
            } catch (_) {}
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),

                    // Avatar
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [ // GÜNCELLENDİ
                            colors.accent.withOpacity(0.3),
                            colors.accent.withOpacity(0.05),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.cardBackground, // GÜNCELLENDİ
                          boxShadow: [
                            BoxShadow(
                              color: colors.accent.withOpacity(0.2), // GÜNCELLENDİ
                              blurRadius: 24,
                              spreadRadius: 0,
                            ),
                          ],
                        ),
                        child: Text(
                          username.isNotEmpty ? username[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontSize: 56,
                            color: colors.accent, // GÜNCELLENDİ
                            fontWeight: FontWeight.w900,
                            shadows: [
                              Shadow(
                                blurRadius: 12,
                                color: colors.accent.withOpacity(0.4), // GÜNCELLENDİ
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Username
                    Text(
                      username,
                      style: TextStyle(
                        color: colors.accent, // GÜNCELLENDİ
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        shadows: [
                          Shadow(
                            blurRadius: 12,
                            color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Bio
                    if (bio.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          bio,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.primaryText.withOpacity(0.8), // GÜNCELLENDİ
                            fontSize: 15,
                            height: 1.6,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.3,
                          ),
                        ),
                      )
                    else
                      Text(
                        'Biyografi belirtilmemiş.',
                        style: TextStyle(
                          color: colors.secondaryText, // GÜNCELLENDİ
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    const SizedBox(height: 32),

                    // İletişim Bilgileri
                    _buildModernCard(colors, theme, // GÜNCELLENDİ
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.accent.withOpacity(0.15), // GÜNCELLENDİ
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.contact_mail,
                                  color: colors.accent, // GÜNCELLENDİ
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                "İletişim Bilgileri",
                                style: TextStyle(
                                  color: colors.accent, // GÜNCELLENDİ
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _buildInfoRow(colors, Icons.email_outlined, "E-posta", email), // GÜNCELLENDİ
                          const SizedBox(height: 16),
                          _buildInfoRow( // GÜNCELLENDİ
                            colors,
                            Icons.phone_outlined,
                            "Telefon",
                            phone.isNotEmpty ? phone : 'Belirtilmemiş',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Futbol Profili
                    _buildModernCard(colors, theme, // GÜNCELLENDİ
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.accent.withOpacity(0.15), // GÜNCELLENDİ
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.sports_soccer,
                                  color: colors.accent, // GÜNCELLENDİ
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                "Futbol Profili",
                                style: TextStyle(
                                  color: colors.accent, // GÜNCELLENDİ
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Beceri Seviyesi ve Baskın Ayak
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Beceri Seviyesi",
                                      style: TextStyle(
                                        color: colors.secondaryText, // GÜNCELLENDİ
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Container(
                                          height: 40,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(12),
                                            color: colors.avatarBg, // GÜNCELLENDİ
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(12),
                                            child: LinearProgressIndicator(
                                              value: (skillLevel.clamp(0, 10)) / 10,
                                              backgroundColor: Colors.transparent,
                                              valueColor: AlwaysStoppedAnimation(colors.accent), // GÜNCELLENDİ
                                              minHeight: 40,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          "$skillLevel / 10",
                                          style: TextStyle(
                                            color: colors.primaryText, // GÜNCELLENDİ
                                            fontWeight: FontWeight.w900,
                                            fontSize: 15,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 2,
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: colors.avatarBg, // GÜNCELLENDİ
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: colors.accent.withOpacity(0.2), // GÜNCELLENDİ
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        "Baskın Ayak",
                                        style: TextStyle(
                                          color: colors.secondaryText, // GÜNCELLENDİ
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        dominantFoot,
                                        style: TextStyle(
                                          color: colors.accent, // GÜNCELLENDİ
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Divider
                          Container(
                            height: 1,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [ // GÜNCELLENDİ
                                  Colors.transparent,
                                  colors.primaryText.withOpacity(0.2),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Mevkiler
                          Text(
                            "Mevkiler",
                            style: TextStyle(
                              color: colors.primaryText.withOpacity(0.9), // GÜNCELLENDİ
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          positions.isEmpty
                              ? Text(
                            "Belirtilmemiş",
                            style: TextStyle(
                              color: colors.secondaryText, // GÜNCELLENDİ
                              fontStyle: FontStyle.italic,
                            ),
                          )
                              : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: positions.map((p) => _buildPill(colors, p)).toList(), // GÜNCELLENDİ
                          ),
                          const SizedBox(height: 20),

                          // Oyun Stili
                          Text(
                            "Oyun Stili",
                            style: TextStyle(
                              color: colors.primaryText.withOpacity(0.9), // GÜNCELLENDİ
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          styles.isEmpty
                              ? Text(
                            "Belirtilmemiş",
                            style: TextStyle(
                              color: colors.secondaryText, // GÜNCELLENDİ
                              fontStyle: FontStyle.italic,
                            ),
                          )
                              : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: styles.map((s) => _buildPill(colors, s, isSecondary: true)).toList(), // GÜNCELLENDİ
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildModernCard(AppColors colors, ThemeData theme, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground, // GÜNCELLENDİ
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.primaryText.withOpacity(0.1), // GÜNCELLENDİ
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            // GÜNCELLENDİ: Temaya duyarlı gölge
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.3)
                : Colors.black.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  // GÜNCELLENDİ: Artık colors alıyor
  Widget _buildInfoRow(AppColors colors, IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(
          icon,
          color: colors.accent.withOpacity(0.8), // GÜNCELLENDİ
          size: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: colors.secondaryText, // GÜNCELLENDİ
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value.isNotEmpty ? value : '—',
            style: TextStyle(
              color: colors.primaryText, // GÜNCELLENDİ
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  // GÜNCELLENDİ: Artık colors alıyor
  Widget _buildPill(AppColors colors, String text, {bool isSecondary = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        // GÜNCELLENDİ
        color: isSecondary ? colors.avatarBg : colors.accent.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          // GÜNCELLENDİ
          color: isSecondary ? colors.accent.withOpacity(0.3) : colors.accent.withOpacity(0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withOpacity(0.1), // GÜNCELLENDİ
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          color: colors.accent, // GÜNCELLENDİ (Her iki durumda da accent)
          fontWeight: FontWeight.w800,
          fontSize: 13,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}