import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'main_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_notifier.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;

  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  double _skillLevel = 3.0;
  String? _preferredFoot = "Sağ ayak";
  final List<String> _selectedPositions = [];
  final List<String> _selectedStyles = [];

  String? _heardFrom;
  String? _downloadReason;

  final List<String> _allPositions = [ 'Kaleci', 'Stoper', 'Sağ Bek', 'Sol Bek', 'Orta Saha (Defansif)', 'Orta Saha (Ofansif)', 'Sağ Kanat', 'Sol Kanat', 'Forvet' ];
  final List<String> _heardFromOptions = [ 'Sosyal Medya', 'Arkadaş', 'Gittiğim Halı Saha', 'YouTuber / Influencer', 'Diğer' ];
  final List<String> _reasonOptions = [ 'Eğlence / Dostluk Maçları', 'Profesyonel Maçlar / Turnuva', 'Takımımı Yönetmek İçin', 'Oyuncu Eksiği Tamamlamak', 'Diğer' ];
  final List<String> _allStyles = [ 'Çalımcı', 'Hızlı', 'Fizikli', 'Teknik', 'Pasör', 'Bitirici', 'Lider' ];
  final List<String> _footOptions = ["Sağ ayak", "Sol ayak", "Her iki ayak"];

  bool _isLoading = true;
  bool get _isViewOnly => widget.userId != null;
  late String _profileUserId;

  @override
  void initState() {
    super.initState();
    _profileUserId = widget.userId ?? FirebaseAuth.instance.currentUser!.uid;
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(_profileUserId).get();
      if (doc.exists) {
        final data = doc.data()!;
        _usernameController.text = data['username'] ?? '';
        _bioController.text = data['bio'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        _skillLevel = (data['skillLevel'] as num?)?.toDouble() ?? 3.0;
        _preferredFoot = data['dominantFoot'];
        if (data['positions'] != null) {
          _selectedPositions.addAll(List<String>.from(data['positions']));
        }
        if (data['playingStyles'] != null) {
          _selectedStyles.addAll(List<String>.from(data['playingStyles']));
        }
        _heardFrom = data['heardFrom'];
        _downloadReason = data['downloadReason'];
      }
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_isViewOnly) return;

    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnackBar("Kullanıcı oturumu bulunamadı.", isError: true, colors: colors, theme: theme);
      return;
    }
    if (_usernameController.text.trim().isEmpty) {
      _showSnackBar("Kullanıcı adı boş bırakılamaz.", isError: true, colors: colors, theme: theme);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final profileData = {
        'username': _usernameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'bio': _bioController.text.trim(),
        'skillLevel': _skillLevel.toInt(),
        'dominantFoot': _preferredFoot,
        'positions': _selectedPositions,
        'playingStyles': _selectedStyles,
        'heardFrom': _heardFrom,
        'downloadReason': _downloadReason,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(profileData, SetOptions(merge: true));

      _showSnackBar("Profilin kaydedildi!", isError: false, colors: colors, theme: theme);

      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainScreen()));
      }
    } catch (e) {
      _showSnackBar("Bir hata oluştu: ${e.toString()}", isError: true, colors: colors, theme: theme);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(_isViewOnly ? "Oyuncu Profili" : "Profilini Oluştur", style: TextStyle(color: colors.accent, fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {
              final newMode = theme.brightness == Brightness.dark
                  ? ThemeMode.light
                  : ThemeMode.dark;
              themeNotifier.setThemeMode(newMode);
            },
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              color: colors.primaryText.withOpacity(0.7),
              size: 24,
            ),
            tooltip: "Temayı Değiştir",
          ),
          if (!_isViewOnly)
            _isLoading
                ? Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: colors.accent, strokeWidth: 3),
              ),
            )
                : IconButton(
              onPressed: _saveProfile,
              icon: Icon(Icons.check_circle, color: colors.accent, size: 28),
              tooltip: "Kaydet",
            )
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: colors.accent))
          : Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colors.background, colors.secondaryBackground.withOpacity(0.5)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: AbsorbPointer(
            absorbing: _isViewOnly,
            child: Column(
              children: [
                _buildInfoCard(
                  context: context,
                  title: "Kişisel Bilgiler",
                  icon: Icons.person_outline,
                  children: [
                    _buildTextField(context, _usernameController, "Kullanıcı Adı*", Icons.person_outline),
                    const SizedBox(height: 16),
                    _buildTextField(context, _phoneController, "Telefon", Icons.phone_outlined, keyboardType: TextInputType.phone),
                    const SizedBox(height: 16),
                    _buildTextField(context, _bioController, "Kısa Biyografi", Icons.edit_note_outlined, maxLines: 3),
                  ],
                ),
                const SizedBox(height: 24),
                _buildInfoCard(
                  context: context,
                  title: "Futbol Bilgileri",
                  icon: Icons.sports_soccer_outlined,
                  children: [
                    _buildSkillSlider(context),
                    const SizedBox(height: 20),
                    _buildPositionSelector(context),
                    const SizedBox(height: 20),
                    _buildStyleSelector(context),
                    const SizedBox(height: 20),
                    _buildDropdown(context, "Baskın Ayağın", Icons.directions_run, _preferredFoot, _footOptions, (val) => setState(() => _preferredFoot = val)),
                  ],
                ),
                const SizedBox(height: 24),
                if (!_isViewOnly)
                  _buildInfoCard(
                    context: context,
                    title: "Geri Bildirim",
                    icon: Icons.feedback_outlined,
                    children: [
                      _buildDropdown(context, "Bizi nereden duydun?", Icons.hearing_outlined, _heardFrom, _heardFromOptions, (val) => setState(() => _heardFrom = val)),
                      const SizedBox(height: 16),
                      _buildDropdown(context, "İndirme nedenin?", Icons.lightbulb_outline, _downloadReason, _reasonOptions, (val) => setState(() => _downloadReason = val)),
                    ],
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({required BuildContext context, required String title, required IconData icon, required List<Widget> children}) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primaryText.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.3)
                : Colors.black.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: colors.accent, size: 24),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  color: colors.accent,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField(BuildContext context, TextEditingController controller, String label, IconData icon, {int maxLines = 1, TextInputType? keyboardType}) {
    final colors = Theme.of(context).extension<AppColors>()!;

    return TextField(
      controller: controller,
      style: TextStyle(color: colors.primaryText),
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colors.secondaryText),
        prefixIcon: Icon(icon, color: colors.accent.withOpacity(0.7)),
        filled: true,
        fillColor: colors.avatarBg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.primaryText.withOpacity(0.1), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.accent, width: 2),
        ),
      ),
    );
  }

  Widget _buildSkillSlider(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Beceri Seviyen: ${_skillLevel.toInt()}/10",
          style: TextStyle(color: colors.primaryText.withOpacity(0.9), fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: colors.accent,
            inactiveTrackColor: colors.avatarBg,
            thumbColor: colors.accent,
            overlayColor: colors.accent.withOpacity(0.2),
            valueIndicatorColor: colors.accent,
            valueIndicatorTextStyle: TextStyle(color: colors.avatarBg, fontWeight: FontWeight.bold),
          ),
          child: Slider(
            value: _skillLevel,
            min: 1,
            max: 10,
            divisions: 9,
            label: _skillLevel.toInt().toString(),
            onChanged: (value) => setState(() => _skillLevel = value),
          ),
        ),
      ],
    );
  }

  Widget _buildMultiSelector({
    required BuildContext context,
    required String title,
    required List<String> allOptions,
    required List<String> selectedOptions,
    required Function(String) onToggle,
  }) {
    final colors = Theme.of(context).extension<AppColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(color: colors.primaryText.withOpacity(0.9), fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: allOptions.map((option) {
            final isSelected = selectedOptions.contains(option);
            return ChoiceChip(
              label: Text(option),
              selected: isSelected,
              onSelected: (selected) => onToggle(option),
              backgroundColor: colors.avatarBg,
              selectedColor: colors.accent,
              labelStyle: TextStyle(
                color: isSelected ? colors.avatarBg : colors.primaryText.withOpacity(0.8),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              shape: StadiumBorder(
                side: BorderSide(
                  color: isSelected ? colors.accent : colors.primaryText.withOpacity(0.2),
                  width: 1.5,
                ),
              ),
              elevation: isSelected ? 4 : 0,
              shadowColor: isSelected ? colors.accent.withOpacity(0.5) : null,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPositionSelector(BuildContext context) {
    return _buildMultiSelector(
      context: context,
      title: "Oynadığın Mevkiler",
      allOptions: _allPositions,
      selectedOptions: _selectedPositions,
      onToggle: (pos) => setState(() {
        if (!_isViewOnly) {
          _selectedPositions.contains(pos) ? _selectedPositions.remove(pos) : _selectedPositions.add(pos);
        }
      }),
    );
  }

  Widget _buildStyleSelector(BuildContext context) {
    return _buildMultiSelector(
      context: context,
      title: "Oyun Stilin",
      allOptions: _allStyles,
      selectedOptions: _selectedStyles,
      onToggle: (style) => setState(() {
        if (!_isViewOnly) {
          _selectedStyles.contains(style) ? _selectedStyles.remove(style) : _selectedStyles.add(style);
        }
      }),
    );
  }

  Widget _buildDropdown(BuildContext context, String label, IconData icon, String? value, List<String> items, ValueChanged<String?> onChanged) {
    final colors = Theme.of(context).extension<AppColors>()!;

    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colors.secondaryText),
        prefixIcon: Icon(icon, color: colors.accent.withOpacity(0.7)),
        filled: true,
        fillColor: colors.avatarBg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.primaryText.withOpacity(0.1), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.accent, width: 2),
        ),
      ),
      dropdownColor: colors.cardBackground,
      style: TextStyle(color: colors.primaryText),
      items: items.map((String item) {
        return DropdownMenuItem<String>(value: item, child: Text(item));
      }).toList(),
    );
  }

  void _showSnackBar(String message, {required bool isError, required AppColors colors, required ThemeData theme}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        message,
        style: TextStyle(color: isError ? Colors.white : colors.avatarBg, fontWeight: FontWeight.w600),
      ),
      backgroundColor: isError ? theme.colorScheme.error : colors.accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }
}
