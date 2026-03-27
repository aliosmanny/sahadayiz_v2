import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'theme/app_theme.dart';
import 'main_screen.dart';
import 'lobby.dart';

class TutorialScreen extends StatefulWidget {
  final String? lobbyId;

  const TutorialScreen({Key? key, this.lobbyId}) : super(key: key);

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _dontShowAgain = false;

  final List<Map<String, dynamic>> _tutorialData = [
    {
      "icon": Icons.sports_soccer,
      "title": "Sahadayız'a Hoş Geldin!",
      "description": "Futbol deneyimini bir üst seviyeye taşımaya hazır mısın? Sahadayız ile maç bulmak ve oynamak artık çok kolay.",
    },
    {
      "icon": Icons.add_circle_outline,
      "title": "Maçlara Katıl & Oluştur!",
      "description": "Çevrendeki maçları keşfet, eksik kadroları tamamla veya kendi maçını organize et.",
    },
    {
      "icon": Icons.emoji_events,
      "title": "Turnuvalar ve Kupalar",
      "description": "Heyecan verici turnuvalara katıl, takımını zafere taşı ve şampiyonluk kupasını kaldır!",
    },
    {
      "icon": Icons.insights,
      "title": "İstatistiklerini Takip Et",
      "description": "Oynadığın maçlar, attığın goller ve performans verilerin hep seninle.",
    },
    {
      "icon": Icons.rocket_launch,
      "title": "Sahaya Çıkmaya Hazır Mısın?",
      "description": "Eksiklerini tamamla, profilini oluştur ve hemen sahaya in!",
    },
  ];

  Future<void> _finishTutorial() async {
    if (_dontShowAgain) {
      final prefs = await SharedPreferences.getInstance();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await prefs.setBool('tutorial_seen_$uid', true);
      }
    }

    if (mounted) {
      if (widget.lobbyId != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => LobbyScreen(lobbyId: widget.lobbyId!)),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainScreen()),
        );
      }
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
