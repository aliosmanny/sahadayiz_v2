import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'theme/app_theme.dart';
import 'admin.dart';

class TutorialAdminScreen extends StatefulWidget {
  final String venueId;

  const TutorialAdminScreen({Key? key, required this.venueId}) : super(key: key);

  @override
  State<TutorialAdminScreen> createState() => _TutorialAdminScreenState();
}

class _TutorialAdminScreenState extends State<TutorialAdminScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _dontShowAgain = false;

  final List<Map<String, dynamic>> _tutorialData = [
    {
      "icon": Icons.admin_panel_settings,
      "title": "Yönetici Paneline Hoş Geldiniz!",
      "description": "Sahanızı ve organizasyonlarınızı tek bir yerden kolayca yönetmeye hazır mısınız?",
    },
    {
      "icon": Icons.stadium,
      "title": "Sahanızı Yönetin",
      "description": "Sahanızın uygunluk durumunu güncelleyin, yeni saatler ekleyin ve maçları kolayca organize edin.",
    },
    {
      "icon": Icons.account_balance_wallet,
      "title": "Finansal Takip",
      "description": "Kazançlarınızı, ödemeleri ve bakiyelerinizi anlık olarak takip edip raporlayın.",
    },
    {
      "icon": Icons.groups,
      "title": "Oyuncu Yönetimi",
      "description": "Sahaya gelen oyuncuları inceleyin, rezervasyonları onaylayın ve eksik kadroları yönetin.",
    },
    {
      "icon": Icons.rule,
      "title": "Kontrol Sizde!",
      "description": "Tesisinizin tüm kontrolü artık parmaklarınızın ucunda. Hemen başlayalım!",
    },
  ];

  Future<void> _finishTutorial() async {
    if (_dontShowAgain) {
      final prefs = await SharedPreferences.getInstance();
      // Use standard key for admin tutorial or specific admin uid. 
      // Since admin login might be email/pass on firestore collection 'venues' rather than separate FirebaseAuth users sometimes,
      // it's safer to store with both user email (if available) and 'admin_tutorial_seen' prefix.
      final email = FirebaseAuth.instance.currentUser?.email ?? "unknown";
      await prefs.setBool('admin_tutorial_seen_$email', true);
    }

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AdminScreen(venueId: widget.venueId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemCount: _tutorialData.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                colors.accent.withOpacity(0.15),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          child: Icon(
                            _tutorialData[index]["icon"],
                            color: colors.accent,
                            size: 100,
                            shadows: [
                              Shadow(
                                blurRadius: 20,
                                color: colors.accent.withOpacity(0.4),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 48),
                        Text(
                          _tutorialData[index]["title"],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.primaryText,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _tutorialData[index]["description"],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.secondaryText,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            
            // Bottom Controls
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  // Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _tutorialData.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: _currentPage == index ? 24 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index ? colors.accent : colors.secondaryText.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  if (_currentPage == _tutorialData.length - 1)
                    Column(
                      children: [
                        Theme(
                          data: Theme.of(context).copyWith(
                            unselectedWidgetColor: colors.secondaryText,
                          ),
                          child: CheckboxListTile(
                            title: Text(
                              "Bir daha gösterme",
                              style: TextStyle(color: colors.primaryText),
                            ),
                            value: _dontShowAgain,
                            onChanged: (value) {
                              setState(() {
                                _dontShowAgain = value ?? false;
                              });
                            },
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: colors.accent,
                            checkColor: colors.avatarBg,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _finishTutorial,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.accent,
                              foregroundColor: colors.avatarBg,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              "BAŞLA",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () {
                            _pageController.animateToPage(
                              _tutorialData.length - 1,
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeInOut,
                            );
                          },
                          child: Text(
                            "ATLA",
                            style: TextStyle(
                              color: colors.secondaryText,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.accent,
                            foregroundColor: colors.avatarBg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                            elevation: 0,
                          ),
                          child: const Text(
                            "İLERİ",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
