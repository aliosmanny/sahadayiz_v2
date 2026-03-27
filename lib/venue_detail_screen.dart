import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart'; // EKLENDİ
import 'create_match_dialog.dart';
import 'theme/app_theme.dart'; // EKLENDİ

class VenueDetailScreen extends StatelessWidget {
  final String venueId;

  const VenueDetailScreen({super.key, required this.venueId});

  // SİLİNDİ: Modern Renk Paleti bloğu
  // static const Color deepGreen = Color(0xFF1A1D29);
  // ...

  @override
  Widget build(BuildContext context) {
    // EKLENDİ: Gerekli tema verilerini al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Scaffold(
      // GÜNCELLENDİ: Arka planı temadan al
      backgroundColor: colors.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // GÜNCELLENDİ: [darkBg, ...] -> [colors.background, colors.secondaryBackground...]
            colors: [colors.background, colors.secondaryBackground.withOpacity(0.7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('venues').doc(venueId).get(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: colors.accent), // GÜNCELLENDİ
                    const SizedBox(height: 20),
                    Text(
                      'Yükleniyor...',
                      style: TextStyle(color: colors.secondaryText), // GÜNCELLENDİ
                    ),
                  ],
                ),
              );
            }

            if (snapshot.hasError) {
              // GÜNCELLENDİ: colors ve theme eklendi
              return _buildErrorState(context, colors, theme);
            }

            if (!snapshot.hasData || !snapshot.data!.exists) {
              // GÜNCELLENDİ: colors ve theme eklendi
              return _buildNotFoundState(context, colors, theme);
            }

            final venueData = snapshot.data!.data() as Map<String, dynamic>;
            final priceText = venueData['price'] != null ? '${venueData['price']} ₺' : 'Belirtilmemiş';
            final rating = venueData['rating'] != null
                ? (venueData['rating'] as num).toStringAsFixed(1)
                : 'N/A';

            return CustomScrollView(
              slivers: [
                // Modern Hero AppBar
                SliverAppBar(
                  expandedHeight: 200,
                  pinned: true,
                  backgroundColor: colors.background, // GÜNCELLENDİ
                  leading: Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.cardBackground.withOpacity(0.9), // GÜNCELLENDİ
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(Icons.arrow_back, color: colors.accent), // GÜNCELLENDİ
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/lobby.jpg',
                          fit: BoxFit.cover,
                        ),
                        // Gradient Overlay
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                colors.background.withOpacity(0.8), // GÜNCELLENDİ
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Başlık Kartı - Hero Style
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                // GÜNCELLENDİ
                                colors.cardBackground.withOpacity(0.9),
                                colors.cardBackground.withOpacity(0.7),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: colors.accent.withOpacity(0.2), width: 2), // GÜNCELLENDİ
                            boxShadow: [
                              BoxShadow(
                                color: colors.accent.withOpacity(0.1), // GÜNCELLENDİ
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                              BoxShadow(
                                // GÜNCELLENDİ: Temaya duyarlı gölge
                                color: theme.brightness == Brightness.dark
                                    ? Colors.black.withOpacity(0.3)
                                    : Colors.black.withOpacity(0.1),
                                blurRadius: 15,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: colors.accent.withOpacity(0.15), // GÜNCELLENDİ
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.stadium,
                                      color: colors.accent, // GÜNCELLENDİ
                                      size: 32,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          venueData['name'],
                                          style: TextStyle(
                                            color: colors.accent, // GÜNCELLENDİ
                                            fontSize: 24,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Halı Saha',
                                          style: TextStyle(
                                            color: colors.secondaryText, // GÜNCELLENDİ
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildStatBadge( // GÜNCELLENDİ
                                      colors,
                                      theme,
                                      Icons.star_rounded,
                                      rating,
                                      'Puan',
                                      Colors.amber, // Puan rengi (sarı) tema dışı kalabilir
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildStatBadge( // GÜNCELLENDİ
                                      colors,
                                      theme,
                                      Icons.price_check,
                                      priceText,
                                      'Saatlik',
                                      colors.accent, // GÜNCELLENDİ
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Bilgiler Başlığı
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.accent.withOpacity(0.15), // GÜNCELLENDİ
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.info_outline, color: colors.accent, size: 20), // GÜNCELLENDİ
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Detaylı Bilgiler',
                              style: TextStyle(
                                color: colors.primaryText, // GÜNCELLENDİ
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Bilgi Kartları
                        _buildInfoCard(colors, theme, // GÜNCELLENDİ
                          Icons.location_on,
                          'Adres',
                          venueData['address'] ?? 'Belirtilmemiş',
                        ),
                        const SizedBox(height: 12),
                        _buildInfoCard(colors, theme, // GÜNCELLENDİ
                          Icons.access_time,
                          'Çalışma Saatleri',
                          venueData['workingHours'] ?? 'Belirtilmemiş',
                        ),
                        const SizedBox(height: 12),
                        _buildInfoCard(colors, theme, // GÜNCELLENDİ
                          Icons.phone,
                          'İletişim',
                          venueData['phone'] ?? 'Belirtilmemiş',
                        ),
                        const SizedBox(height: 32),

                        // Etkinlikler Bölümü
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.accent.withOpacity(0.15), // GÜNCELLENDİ
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.event, color: colors.accent, size: 20), // GÜNCELLENDİ
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Yaklaşan Etkinlikler',
                              style: TextStyle(
                                color: colors.primaryText, // GÜNCELLENDİ
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Maç Oluştur Butonu
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.accent,
                            foregroundColor: colors.avatarBg,
                            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ).copyWith(
                            elevation: ButtonStyleButton.allOrNull<double>(8.0),
                          ),
                          onPressed: () => _showCreateMatchDialog(context, colors, theme, venueId),
                          child: const Text('Maç Oluştur'),
                        ),
                        const SizedBox(height: 32),

                        const SizedBox(height: 32),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }


  void _showCreateMatchDialog(BuildContext context, AppColors colors, ThemeData theme, String venueId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return CreateMatchDialog(venueId: venueId);
      },
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildStatBadge(AppColors colors, ThemeData theme, IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.avatarBg, // GÜNCELLENDİ
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: colors.primaryText, // GÜNCELLENDİ
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: colors.secondaryText, // GÜNCELLENDİ
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildInfoCard(AppColors colors, ThemeData theme, IconData icon, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.6), // GÜNCELLENDİ
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primaryText.withOpacity(0.08)), // GÜNCELLENDİ
        boxShadow: [
          BoxShadow(
            // GÜNCELLENDİ
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.2)
                : Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.accent.withOpacity(0.15), // GÜNCELLENDİ
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: colors.accent, size: 24), // GÜNCELLENDİ
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.secondaryText, // GÜNCELLENDİ
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: colors.primaryText, // GÜNCELLENDİ
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildErrorState(BuildContext context, AppColors colors, ThemeData theme) {
    return Scaffold(
      backgroundColor: colors.background, // GÜNCELLENDİ
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withOpacity(0.1), // GÜNCELLENDİ
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.error_outline, color: theme.colorScheme.error, size: 64), // GÜNCELLENDİ
                ),
                const SizedBox(height: 24),
                Text(
                  'Bir Hata Oluştu',
                  style: TextStyle(
                    color: colors.primaryText, // GÜNCELLENDİ
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Halı saha bilgileri yüklenirken bir sorun oluştu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.secondaryText, // GÜNCELLENDİ
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Geri Dön'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent, // GÜNCELLENDİ
                    foregroundColor: colors.avatarBg, // GÜNCELLENDİ
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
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
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildNotFoundState(BuildContext context, AppColors colors, ThemeData theme) {
    return Scaffold(
      backgroundColor: colors.background, // GÜNCELLENDİ
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colors.accent.withOpacity(0.1), // GÜNCELLENDİ
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.location_off, color: colors.accent, size: 64), // GÜNCELLENDİ
                ),
                const SizedBox(height: 24),
                Text(
                  'Halı Saha Bulunamadı',
                  style: TextStyle(
                    color: colors.primaryText, // GÜNCELLENDİ
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Aradığınız halı saha bilgilerine ulaşılamadı.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.secondaryText, // GÜNCELLENDİ
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Geri Dön'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent, // GÜNCELLENDİ
                    foregroundColor: colors.avatarBg, // GÜNCELLENDİ
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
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
    );
  }
}