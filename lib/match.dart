import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'venue_detail_screen.dart';
import 'lobby2.dart';
import 'loading_animation_screen.dart';
import 'theme/app_theme.dart'; // EKLENDİ (Göreli yol)

const List<String> turkishProvinces = [
  'Adana', 'Adıyaman', 'Afyonkarahisar', 'Ağrı', 'Amasya', 'Ankara', 'Antalya', 'Artvin',
  'Aydın', 'Balıkesir', 'Bilecik', 'Bingöl', 'Bitlis', 'Bolu', 'Burdur', 'Bursa', 'Çanakkale',
  'Çankırı', 'Çorum', 'Denizli', 'Diyarbakar', 'Edirne', 'Elazığ', 'Erzincan', 'Erzurum', 'Eskişehir',
  'Gaziantep', 'Giresun', 'Gümüşhane', 'Hakkâri', 'Hatay', 'Isparta', 'Mersin', 'İstanbul',
  'İzmir', 'Kars', 'Kastamonu', 'Kayseri', 'Kırklareli', 'Kırşehir', 'Kocaeli', 'Konya',
  'Kütahya', 'Malatya', 'Manisa', 'Kahramanmaraş', 'Mardin', 'Muğla', 'Muş', 'Nevşehir',
  'Niğde', 'Ordu', 'Rize', 'Sakarya', 'Samsun', 'Siirt', 'Sinop', 'Sivas', 'Tekirdağ',
  'Tokat', 'Trabzon', 'Tunceli', 'Şanlıurfa', 'Uşak', 'Van', 'Yozgat', 'Zonguldak',
  'Aksaray', 'Bayburt', 'Karaman', 'Kırıkkale', 'Batman', 'Şırnak', 'Bartın', 'Ardahan',
  'Iğdır', 'Yalova', 'Karabük', 'Kilis', 'Osmaniye', 'Düzce'
];

class MatchFinderScreen extends StatefulWidget {
  const MatchFinderScreen({super.key});

  @override
  State<MatchFinderScreen> createState() => _MatchFinderScreenState();
}

class _MatchFinderScreenState extends State<MatchFinderScreen> {
  String _selectedCity = 'Kütahya';

  // SİLİNDİ: Modern Renk Paleti bloğu
  // static const Color deepGreen = Color(0xFF1A1D29);
  // ...

  @override
  Widget build(BuildContext context) {
    // EKLENDİ: Gerekli tema verilerini al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // GÜNCELLENDİ
            colors: [colors.background, colors.secondaryBackground.withOpacity(0.7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // Modern AppBar
              SliverAppBar(
                backgroundColor: Colors.transparent,
                pinned: true,
                expandedHeight: 120,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        // GÜNCELLENDİ
                        colors: [colors.background, colors.secondaryBackground.withOpacity(0.5)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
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
                                child: Icon(Icons.sports_soccer, color: colors.accent, size: 28), // GÜNCELLENDİ
                              ),
                              const SizedBox(width: 16),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Maç Bul',
                                    style: TextStyle(
                                      color: colors.accent, // GÜNCELLENDİ
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      shadows: [
                                        Shadow(
                                          blurRadius: 8,
                                          color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    'Halı saha ve lobi ara',
                                    style: TextStyle(
                                      color: colors.secondaryText, // GÜNCELLENDİ
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Şehir Seçici - Geliştirilmiş
                      _buildCitySelector(colors, theme), // GÜNCELLENDİ
                      const SizedBox(height: 20),

                      // Lobiler Butonu - Daha belirgin
                      _buildLobbiesButton(colors), // GÜNCELLENDİ
                      const SizedBox(height: 32),

                      // Sahadayız Resmi
                      _buildSahadayizImage(theme), // GÜNCELLENDİ
                      const SizedBox(height: 32),

                      // Bölüm Başlığı
                      Row(
                        children: [
                          Icon(Icons.location_city, color: colors.accent, size: 24), // GÜNCELLENDİ
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Popüler Halı Sahalar',
                                  style: TextStyle(
                                    color: colors.accent, // GÜNCELLENDİ
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  _selectedCity,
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
                      const SizedBox(height: 16),

                      // Halı Sahalar Listesi
                      FutureBuilder<QuerySnapshot>(
                        future: FirebaseFirestore.instance
                            .collection('venues')
                            .where('city', isEqualTo: _selectedCity)
                            .get(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return Center(
                              child: Column(
                                children: [
                                  const SizedBox(height: 40),
                                  CircularProgressIndicator(color: colors.accent), // GÜNCELLENDİ
                                  const SizedBox(height: 16),
                                  Text(
                                    'Halı sahalar yükleniyor...',
                                    style: TextStyle(color: colors.secondaryText), // GÜNCELLENDİ
                                  ),
                                ],
                              ),
                            );
                          }
                          if (snapshot.hasError) {
                            return _buildErrorState(colors, theme); // GÜNCELLENDİ
                          }
                          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                            return _buildNoVenuePlaceholder(colors, theme); // GÜNCELLENDİ
                          }
                          final venues = snapshot.data!.docs;
                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: venues.length,
                            itemBuilder: (context, index) {
                              final venueData = venues[index].data() as Map<String, dynamic>;
                              final venueId = venues[index].id;
                              return _buildVenueCard(colors, theme, venueData, venueId, index); // GÜNCELLENDİ
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildCitySelector(AppColors colors, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.8), // GÜNCELLENDİ
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.accent.withOpacity(0.2)), // GÜNCELLENDİ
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.location_on, color: colors.accent, size: 24), // GÜNCELLENDİ
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCity,
                  isExpanded: true,
                  icon: Icon(Icons.keyboard_arrow_down_rounded, color: colors.accent, size: 28), // GÜNCELLENDİ
                  dropdownColor: colors.cardBackground, // GÜNCELLENDİ
                  style: TextStyle(
                    color: colors.primaryText, // GÜNCELLENDİ
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedCity = newValue!;
                    });
                  },
                  items: turkishProvinces.map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // GÜNCELLENDİ: Artık colors alıyor
  Widget _buildLobbiesButton(AppColors colors) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [colors.accent, colors.accent.withOpacity(0.8)], // GÜNCELLENDİ
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => LoadingAnimationScreen(
                  animationPath: 'assets/images/foot.json',
                  destinationScreen: const LobbyListScreen(),
                  durationInSeconds: 3,
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.groups, color: colors.avatarBg, size: 28), // GÜNCELLENDİ
                const SizedBox(width: 12),
                Text(
                  'MEVCUT LOBİLERİ GÖR',
                  style: TextStyle(
                    color: colors.avatarBg, // GÜNCELLENDİ
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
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
  Widget _buildVenueCard(AppColors colors, ThemeData theme, Map<String, dynamic> venue, String venueId, int index) {
    final priceText = venue['price'] != null ? '${venue['price']} ₺/saat' : 'Fiyat belirsiz';
    final rating = venue['rating'] != null
        ? (venue['rating'] as num).toStringAsFixed(1)
        : '0.0';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.8), // GÜNCELLENDİ
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.accent.withOpacity(0.1)), // GÜNCELLENDİ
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => LoadingAnimationScreen(
                  animationPath: 'assets/images/foot.json',
                  destinationScreen: VenueDetailScreen(venueId: venueId),
                  durationInSeconds: 3,
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Sıra Numarası Badge
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.accent.withOpacity(0.15), // GÜNCELLENDİ
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: colors.accent, // GÜNCELLENDİ
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // İçerik
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        venue['name'],
                        style: TextStyle(
                          color: colors.accent, // GÜNCELLENDİ
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.location_on, color: colors.secondaryText, size: 14), // GÜNCELLENDİ
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              venue['address'],
                              style: TextStyle(
                                color: colors.secondaryText, // GÜNCELLENDİ
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: colors.avatarBg, // GÜNCELLENDİ
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.star, color: Colors.amber, size: 14), // Sarı kalabilir
                                const SizedBox(width: 4),
                                Text(
                                  rating,
                                  style: TextStyle(
                                    color: colors.primaryText, // GÜNCELLENDİ
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            priceText,
                            style: TextStyle(
                              color: colors.accent, // GÜNCELLENDİ
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Ok İşareti
                Icon(Icons.arrow_forward_ios_rounded, color: colors.accent.withOpacity(0.5), size: 20), // GÜNCELLENDİ
              ],
            ),
          ),
        ),
      ),
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildNoVenuePlaceholder(AppColors colors, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.5), // GÜNCELLENDİ
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.primaryText.withOpacity(0.1)), // GÜNCELLENDİ
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.accent.withOpacity(0.1), // GÜNCELLENDİ
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.location_off, color: colors.accent, size: 48), // GÜNCELLENDİ
          ),
          const SizedBox(height: 20),
          Text(
            'Henüz Halı Saha Yok',
            style: TextStyle(
              color: colors.primaryText, // GÜNCELLENDİ
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bu şehir için henüz anlaşmalı halı sahamız bulunmuyor.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.secondaryText, // GÜNCELLENDİ
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildErrorState(AppColors colors, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.5), // GÜNCELLENDİ
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)), // GÜNCELLENDİ
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: theme.colorScheme.error, size: 48), // GÜNCELLENDİ
          const SizedBox(height: 16),
          Text(
            'Bir hata oluştu',
            style: TextStyle(
              color: colors.primaryText, // GÜNCELLENDİ
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Lütfen daha sonra tekrar deneyin.',
            style: TextStyle(
              color: colors.secondaryText, // GÜNCELLENDİ
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // GÜNCELLENDİ: Artık theme alıyor
  Widget _buildSahadayizImage(ThemeData theme) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: const DecorationImage(
          image: AssetImage('assets/images/sahadayiz.jpg'),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            // GÜNCELLENDİ: Temaya duyarlı gölge
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.3)
                : Colors.black.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
    );
  }
}