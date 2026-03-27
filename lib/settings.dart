import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'profile_screen.dart';
import 'theme/app_theme.dart'; // EKLENDİ (Göreli yol)

// Türkçe tarih formatlayıcı (Değişiklik yok)
String _twoDigits(int n) => n.toString().padLeft(2, '0');
String _monthName(int m) {
  const months = [
    'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'
  ];
  return months[(m - 1).clamp(0, 11)];
}
String formatTimestamp(dynamic ts) {
  // ... (Bu fonksiyon aynı kalır)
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


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // SİLİNDİ: Modern Renk Paleti bloğu
  // static const Color deepGreen = Color(0xFF1A1D29);
  // ...

  final user = FirebaseAuth.instance.currentUser;
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  late TextEditingController _usernameController;
  late TextEditingController _bioController;
  late TextEditingController _phoneController;

  double _skillLevel = 5;
  String? _dominantFoot;
  String? _downloadReason;
  String? _heardFrom;
  List<String> _playingStyles = [];
  List<String> _positions = [];

  // ... (Option listeleri aynı kalır)
  final List<String> _playingStyleOptions = ["Teknik", "Pasör", "Lider", "Hızlı", "Defansif"];
  final List<String> _positionOptions = [
    "Kaleci", "Stoper", "Sağ Bek", "Sol Bek", "Orta Saha (Defansif)", "Orta Saha (Ofansif)", "Sağ Kanat", "Sol Kanat", "Forvet"
  ];
  final List<String> _footOptions = ["Sağ ayak", "Sol ayak", "İki ayak"];
  final List<String> _reasonOptions = ["Eğlence / Dostluk Maçları", "Rekabet", "Profesyonel Deneyim"];
  final List<String> _heardFromOptions = ["Arkadaş", "Sosyal Medya", "Reklam", "Diğer"];


  bool _isDataLoaded = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _bioController = TextEditingController();
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    // EKLENDİ: SnackBar için theme ve colors'ı al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    setState(() => _isLoading = true);

    try {
      if (user != null) {
        // ... (Firebase update logic'i aynı)
        await FirebaseFirestore.instance.collection('users').doc(user!.uid).update({
          'username': _usernameController.text.trim(),
          'bio': _bioController.text.trim(),
          'phone': _phoneController.text.trim(),
          'skillLevel': _skillLevel.toInt(),
          'dominantFoot': _dominantFoot,
          'downloadReason': _downloadReason,
          'heardFrom': _heardFrom,
          'playingStyles': _playingStyles,
          'positions': _positions,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Profil başarıyla güncellendi!', style: TextStyle(color: colors.avatarBg)), // GÜNCELLENDİ
            backgroundColor: colors.accent, // GÜNCELLENDİ
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: theme.colorScheme.error, // GÜNCELLENDİ
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // EKLENDİ: Gerekli tema verilerini al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    if (user == null) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration( // GÜNCELLENDİ
            gradient: LinearGradient(
              colors: [colors.background, colors.secondaryBackground],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Center(
            child: Text(
              "Giriş yapılmamış. Lütfen giriş yapın.",
              style: TextStyle(color: colors.secondaryText, fontSize: 16), // GÜNCELLENDİ
            ),
          ),
        ),
      );
    }

    final docStream = FirebaseFirestore.instance.collection('users').doc(user!.uid).snapshots();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          "PROFİLİ DÜZENLE",
          style: TextStyle(
            color: colors.accent, // GÜNCELLENDİ
            fontWeight: FontWeight.w900,
            fontSize: 20,
            letterSpacing: 1.5,
            shadows: [
              Shadow(
                blurRadius: 12,
                color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
              ),
            ],
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: colors.accent), // GÜNCELLENDİ
      ),
      body: Container(
        decoration: BoxDecoration( // GÜNCELLENDİ
          gradient: LinearGradient(
            colors: [colors.background, colors.secondaryBackground],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: docStream,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Center(
                child: CircularProgressIndicator(
                  color: colors.accent, // GÜNCELLENDİ
                  strokeWidth: 3,
                ),
              );
            }
            final data = snapshot.data!.data() ?? {};

            // ... (_isDataLoaded logic'i aynı kalır)
            if (!_isDataLoaded) {
              _usernameController.text = data['username'] ?? '';
              _bioController.text = data['bio'] ?? '';
              _phoneController.text = data['phone'] ?? '';
              _skillLevel = (data['skillLevel'] ?? 5).toDouble();
              _dominantFoot = data['dominantFoot'];
              _downloadReason = data['downloadReason'];
              _heardFrom = data['heardFrom'];
              _playingStyles = List<String>.from(data['playingStyles'] ?? []);
              _positions = List<String>.from(data['positions'] ?? []);
              _isDataLoaded = true;
            }


            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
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
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.cardBackground, // GÜNCELLENDİ
                            boxShadow: [
                              BoxShadow(
                                color: colors.accent.withOpacity(0.2), // GÜNCELLENDİ
                                blurRadius: 20,
                                spreadRadius: 0,
                              ),
                            ],
                          ),
                          child: Text(
                            _usernameController.text.isNotEmpty
                                ? _usernameController.text[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontSize: 48,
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
                      const SizedBox(height: 32),

                      // Temel Bilgiler Bölümü
                      _buildSectionHeader(colors, Icons.person, "Temel Bilgiler"), // GÜNCELLENDİ
                      const SizedBox(height: 16),

                      _buildTextField( // GÜNCELLENDİ
                        colors: colors,
                        theme: theme,
                        controller: _usernameController,
                        label: 'Kullanıcı Adı',
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 16),

                      _buildTextField( // GÜNCELLENDİ
                        colors: colors,
                        theme: theme,
                        controller: _bioController,
                        label: 'Biyografi',
                        icon: Icons.info_outline,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),

                      _buildTextField( // GÜNCELLENDİ
                        colors: colors,
                        theme: theme,
                        controller: _phoneController,
                        label: 'Telefon',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 32),

                      // Futbol Profili Bölümü
                      _buildSectionHeader(colors, Icons.sports_soccer, "Futbol Profili"), // GÜNCELLENDİ
                      const SizedBox(height: 16),

                      _buildDropdown( // GÜNCELLENDİ
                        colors: colors,
                        theme: theme,
                        value: _dominantFoot,
                        label: "Baskın Ayak",
                        icon: Icons.directions_run,
                        items: _footOptions,
                        onChanged: (v) => setState(() => _dominantFoot = v),
                      ),
                      const SizedBox(height: 16),

                      // Yetenek Seviyesi Slider
                      _buildCard(colors, theme, // GÜNCELLENDİ
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.star_outline,
                                  color: colors.accent.withOpacity(0.8), // GÜNCELLENDİ
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  "Yetenek Seviyesi",
                                  style: TextStyle(
                                    color: colors.primaryText.withOpacity(0.9), // GÜNCELLENDİ
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: colors.accent.withOpacity(0.15), // GÜNCELLENDİ
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    "${_skillLevel.toInt()} / 10",
                                    style: TextStyle(
                                      color: colors.accent, // GÜNCELLENDİ
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SliderTheme(
                              data: SliderThemeData(
                                activeTrackColor: colors.accent, // GÜNCELLENDİ
                                inactiveTrackColor: colors.avatarBg, // GÜNCELLENDİ
                                thumbColor: colors.accent, // GÜNCELLENDİ
                                overlayColor: colors.accent.withOpacity(0.2), // GÜNCELLENDİ
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
                                trackHeight: 8,
                              ),
                              child: Slider(
                                value: _skillLevel,
                                min: 1,
                                max: 10,
                                divisions: 9,
                                onChanged: (v) => setState(() => _skillLevel = v),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Oyun Tarzları
                      _buildCard(colors, theme, // GÜNCELLENDİ
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.style_outlined,
                                  color: colors.accent.withOpacity(0.8), // GÜNCELLENDİ
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  "Oyun Tarzları",
                                  style: TextStyle(
                                    color: colors.primaryText.withOpacity(0.9), // GÜNCELLENDİ
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ..._playingStyleOptions.map((style) {
                              final isSelected = _playingStyles.contains(style);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (isSelected) {
                                        _playingStyles.remove(style);
                                      } else {
                                        _playingStyles.add(style);
                                      }
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: isSelected ? colors.accent.withOpacity(0.15) : colors.avatarBg, // GÜNCELLENDİ
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isSelected ? colors.accent.withOpacity(0.5) : colors.primaryText.withOpacity(0.1), // GÜNCELLENDİ
                                        width: isSelected ? 2 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          isSelected ? Icons.check_circle : Icons.circle_outlined,
                                          color: isSelected ? colors.accent : colors.secondaryText, // GÜNCELLENDİ
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          style,
                                          style: TextStyle(
                                            color: isSelected ? colors.accent : colors.primaryText.withOpacity(0.8), // GÜNCELLENDİ
                                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Pozisyonlar
                      _buildCard(colors, theme, // GÜNCELLENDİ
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  color: colors.accent.withOpacity(0.8), // GÜNCELLENDİ
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  "Oynadığı Pozisyonlar",
                                  style: TextStyle(
                                    color: colors.primaryText.withOpacity(0.9), // GÜNCELLENDİ
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ..._positionOptions.map((pos) {
                              final isSelected = _positions.contains(pos);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (isSelected) {
                                        _positions.remove(pos);
                                      } else {
                                        _positions.add(pos);
                                      }
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: isSelected ? colors.accent.withOpacity(0.15) : colors.avatarBg, // GÜNCELLENDİ
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isSelected ? colors.accent.withOpacity(0.5) : colors.primaryText.withOpacity(0.1), // GÜNCELLENDİ
                                        width: isSelected ? 2 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          isSelected ? Icons.check_circle : Icons.circle_outlined,
                                          color: isSelected ? colors.accent : colors.secondaryText, // GÜNCELLENDİ
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          pos,
                                          style: TextStyle(
                                            color: isSelected ? colors.accent : colors.primaryText.withOpacity(0.8), // GÜNCELLENDİ
                                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Diğer Bilgiler Bölümü
                      _buildSectionHeader(colors, Icons.more_horiz, "Diğer Bilgiler"), // GÜNCELLENDİ
                      const SizedBox(height: 16),

                      _buildDropdown( // GÜNCELLENDİ
                        colors: colors,
                        theme: theme,
                        value: _downloadReason,
                        label: "Kayıt Olma Nedeni",
                        icon: Icons.question_answer_outlined,
                        items: _reasonOptions,
                        onChanged: (v) => setState(() => _downloadReason = v),
                      ),
                      const SizedBox(height: 16),

                      _buildDropdown( // GÜNCELLENDİ
                        colors: colors,
                        theme: theme,
                        value: _heardFrom,
                        label: "Uygulamayı Nereden Duydun",
                        icon: Icons.hearing_outlined,
                        items: _heardFromOptions,
                        onChanged: (v) => setState(() => _heardFrom = v),
                      ),
                      const SizedBox(height: 40),

                      // Kaydet Butonu
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
                              blurRadius: 20,
                              spreadRadius: 0,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 56),
                            backgroundColor: colors.accent, // GÜNCELLENDİ
                            foregroundColor: colors.avatarBg, // GÜNCELLENDİ
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _isLoading
                              ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.avatarBg, // GÜNCELLENDİ
                            ),
                          )
                              : const Text(
                            "DEĞİŞİKLİKLERİ KAYDET",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // GÜNCELLENDİ: Artık colors alıyor
  Widget _buildSectionHeader(AppColors colors, IconData icon, String title) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colors.accent.withOpacity(0.15), // GÜNCELLENDİ
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: colors.accent, size: 20), // GÜNCELLENDİ
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            color: colors.accent, // GÜNCELLENDİ
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            shadows: [
              Shadow(
                blurRadius: 8,
                color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
              ),
            ],
          ),
        ),
      ],
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildCard(AppColors colors, ThemeData theme, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildTextField({
    required AppColors colors,
    required ThemeData theme,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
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
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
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

  // GÜNCELLENDİ: Artık colors ve theme alıyor
  Widget _buildDropdown({
    required AppColors colors,
    required ThemeData theme,
    required String? value,
    required String label,
    required IconData icon,
    required List<String> items,
    required void Function(String?) onChanged,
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
      child: DropdownButtonFormField<String>(
        value: value,
        dropdownColor: colors.cardBackground, // GÜNCELLENDİ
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
        items: items.map((item) {
          return DropdownMenuItem(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: onChanged,
        icon: Icon(
          Icons.keyboard_arrow_down,
          color: colors.accent.withOpacity(0.7), // GÜNCELLENDİ
        ),
      ),
    );
  }
}