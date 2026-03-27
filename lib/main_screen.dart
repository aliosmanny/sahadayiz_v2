import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sahadayiz2/friends.dart';
import 'package:sahadayiz2/lobby.dart';
import 'package:sahadayiz2/match.dart';
import 'package:sahadayiz2/profile2_screen.dart';
import 'package:sahadayiz2/theme/app_theme.dart';
import 'package:sahadayiz2/tournament_animation.dart';
import 'package:sahadayiz2/team.dart';

class BalanceWidget extends StatefulWidget {
  const BalanceWidget({super.key});

  @override
  State<BalanceWidget> createState() => _BalanceWidgetState();
}

class _BalanceWidgetState extends State<BalanceWidget> {
  bool _isBalanceVisible = true;
  final user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;

    if (user == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user!.uid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final balance = (userData['balance'] ?? 0).toDouble();

        return GestureDetector(
          onTap: () {
            setState(() {
              _isBalanceVisible = !_isBalanceVisible;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
                color: colors.cardBackground.withOpacity(0.8),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.accent.withOpacity(0.5))),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isBalanceVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                  color: colors.primaryText.withOpacity(0.7),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  _isBalanceVisible ? '${balance.toStringAsFixed(2)} TL' : '*** TL',
                  style: TextStyle(
                    color: colors.primaryText,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const HomeContent(),
      const MatchFinderScreen(),
      const SizedBox(), // Replace with placeholder for layout, as it will be pushed fullscreen instead
      const FriendsScreen(),
      const Profile2Screen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: _screens,
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            right: 16,
            child: const BalanceWidget(),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: theme.brightness == Brightness.dark
                  ? Colors.black.withOpacity(0.3)
                  : Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            if (index == 2) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TournamentAnimationScreen()),
              );
              return;
            }
            setState(() {
              _selectedIndex = index;
            });
          },
          backgroundColor: colors.background,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: colors.accent,
          unselectedItemColor: colors.primaryText.withOpacity(0.4),
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Ana Sayfa',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.sports_soccer_outlined),
              activeIcon: Icon(Icons.sports_soccer),
              label: 'Maç Bul',
            ),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700), // Golden color
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.emoji_events,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              activeIcon: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withOpacity(0.6),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.emoji_events,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              label: 'Turnuvalar',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              activeIcon: Icon(Icons.people),
              label: 'Arkadaşlar',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  final user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    if (user == null) {
      return Center(child: Text("Giriş yapılmamış.", style: TextStyle(color: colors.primaryText)));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user!.uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Bir hata oluştu.', style: TextStyle(color: colors.primaryText)));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: colors.accent));
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          FirebaseFirestore.instance.collection('users').doc(user!.uid).set({
            'username': user!.displayName ?? 'İsimsiz',
            'balance': 0,
            'rating': 0.0, // Varsayılan rating eklendi
            'ratingCount': 0,
            'upcomingMatches': [],
            'pastMatches': [],
            'stats': {'totalMatches': 0, 'wins': 0, 'draws': 0, 'goals': 0},
          }, SetOptions(merge: true));
          return Center(child: CircularProgressIndicator(color: colors.accent));
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final userName = data['username'] ?? 'İsimsiz';
        final stats = Map<String, dynamic>.from(data['stats'] ?? {});
        // Kullanıcının rating bilgisini çekiyoruz, yoksa 0.0
        final userRating = (data['rating'] ?? 0.0).toDouble();

        return Scaffold(
          backgroundColor: colors.background,
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors.background, colors.secondaryBackground.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    floating: true,
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    expandedHeight: 120,
                    leading: const SizedBox.shrink(),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 45, 20, 0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Hoş geldin,",
                                      style: TextStyle(
                                          color: colors.primaryText.withOpacity(0.8),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w400)),
                                  const SizedBox(height: 4),
                                  Text(
                                    userName,
                                    style: TextStyle(
                                      color: colors.accent,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      shadows: [Shadow(blurRadius: 8, color: colors.accent.withOpacity(0.4))],
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: colors.accent, width: 2),
                                boxShadow: [BoxShadow(color: colors.accent.withOpacity(0.3), blurRadius: 12)],
                              ),
                              child: CircleAvatar(
                                radius: 28,
                                backgroundColor: colors.cardBackground,
                                child: Text(
                                  userName.isNotEmpty ? userName[0].toUpperCase() : '',
                                  style: TextStyle(color: colors.accent, fontSize: 24, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildPastMatchNotification(colors, theme),
                          const SizedBox(height: 24),
                          // Reyting bilgisini buraya gönderiyoruz
                          _buildStatsRow(stats, userRating, colors, theme),
                          const SizedBox(height: 24),
                          _buildSectionTitle("Katıldığın Etkinlikler", Icons.calendar_today, colors),
                          const SizedBox(height: 12),
                          _buildUpcomingMatches(colors, theme),
                          const SizedBox(height: 24),
                          _buildImageCard(theme),
                          const SizedBox(height: 24),
                          _buildSectionTitle("Geçmiş Maçlar", Icons.history, colors),
                          const SizedBox(height: 12),
                          _buildPastMatches(colors, theme),
                          const SizedBox(height: 24),
                          _buildCommunitySection(context, colors),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildUpcomingMatches(AppColors colors, ThemeData theme) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('lobbies')
          .where('players', arrayContains: currentUser.uid)
          .snapshots(),
      builder: (context, lobbySnapshot) {
        if (lobbySnapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: colors.accent));
        }
        if (!lobbySnapshot.hasData || lobbySnapshot.data!.docs.isEmpty) {
          return Text('Henüz bir etkinliğe katılmadınız.', style: TextStyle(color: colors.primaryText));
        }

        final userLobbies = lobbySnapshot.data!.docs;

        if (userLobbies.isEmpty) {
          return Text('Henüz bir etkinliğe katılmadınız.', style: TextStyle(color: colors.primaryText));
        }

        return SizedBox(
          height: 190,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: userLobbies.length,
            itemBuilder: (context, index) {
              final lobbyDoc = userLobbies[index];
              final lobbyData = lobbyDoc.data() as Map<String, dynamic>;
              final matchId = lobbyData['matchId'];

              if (matchId == null) return const SizedBox.shrink();

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('matches').doc(matchId).get(),
                builder: (context, matchSnapshot) {
                  if (!matchSnapshot.hasData) return const SizedBox.shrink();

                  final matchData = matchSnapshot.data!.data() as Map<String, dynamic>;
                  final matchDate = (matchData['date'] as Timestamp).toDate();
                  final startTime = matchData['startTime'] ?? '';
                  final timeParts = startTime.split(':');
                  final hour = int.parse(timeParts[0]);
                  final minute = int.parse(timeParts[1]);

                  final matchDateTime = DateTime(matchDate.year, matchDate.month, matchDate.day, hour, minute);

                  if (matchDateTime.isBefore(DateTime.now())) {
                    return const SizedBox.shrink();
                  }

                  return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance.collection('venues').doc(lobbyData['venueId']).get(),
                      builder: (context, venueSnapshot) {
                        if (!venueSnapshot.hasData) {
                          return const SizedBox.shrink();
                        }
                        final venueData = venueSnapshot.data!.data() as Map<String, dynamic>;

                        return Container(
                          width: 250,
                          margin: EdgeInsets.only(right: index < userLobbies.length - 1 ? 16 : 0),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.cardBackground.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: colors.primaryText.withOpacity(0.2),
                              width: 1.5,
                            ),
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
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: colors.accent.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${matchDate.day}.${matchDate.month}.${matchDate.year}',
                                  style: TextStyle(
                                    color: colors.accent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                venueData['name'] ?? '',
                                style: TextStyle(
                                  color: colors.accent,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(Icons.location_on, color: colors.primaryText, size: 14),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      venueData['address'] ?? '',
                                      style: TextStyle(
                                        color: colors.primaryText.withOpacity(0.9),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.access_time, color: colors.primaryText, size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${matchData['startTime'] ?? ''} - ${matchData['endTime'] ?? ''}',
                                    style: TextStyle(
                                      color: colors.primaryText.withOpacity(0.9),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => LobbyScreen(lobbyId: lobbyDoc.id),
                                      ),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: colors.accent,
                                    side: BorderSide(color: colors.accent, width: 1.5),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text(
                                    "LOBİYE GİT",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      });
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPastMatches(AppColors colors, ThemeData theme) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('lobbies')
          .where('players', arrayContains: currentUser.uid)
          .snapshots(),
      builder: (context, lobbySnapshot) {
        if (lobbySnapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: colors.accent));
        }
        if (!lobbySnapshot.hasData || lobbySnapshot.data!.docs.isEmpty) {
          return Text('Henüz bir geçmiş maçınız yok.', style: TextStyle(color: colors.primaryText));
        }

        final userLobbies = lobbySnapshot.data!.docs;

        if (userLobbies.isEmpty) {
          return Text('Henüz bir geçmiş maçınız yok.', style: TextStyle(color: colors.primaryText));
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: userLobbies.length,
          itemBuilder: (context, index) {
            final lobbyDoc = userLobbies[index];
            final lobbyData = lobbyDoc.data() as Map<String, dynamic>;
            final matchId = lobbyData['matchId'];

            if (matchId == null) return const SizedBox.shrink();

            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance.collection('matches').doc(matchId).get(),
              builder: (context, matchSnapshot) {
                if (!matchSnapshot.hasData) return const SizedBox.shrink();

                final matchData = matchSnapshot.data!.data() as Map<String, dynamic>;

                final matchDate = (matchData['date'] as Timestamp).toDate();
                final startTime = matchData['startTime'] ?? '';
                final timeParts = startTime.split(':');
                final hour = int.parse(timeParts[0]);
                final minute = int.parse(timeParts[1]);

                final matchDateTime = DateTime(matchDate.year, matchDate.month, matchDate.day, hour, minute);

                if (matchDateTime.isAfter(DateTime.now())) {
                  return const SizedBox.shrink();
                }

                return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('venues').doc(lobbyData['venueId']).get(),
                    builder: (context, venueSnapshot) {
                      if (!venueSnapshot.hasData) {
                        return const SizedBox.shrink();
                      }
                      final venueData = venueSnapshot.data!.data() as Map<String, dynamic>;

                      return _buildPastMatchCard(
                          {
                            ...matchData,
                            "location": venueData['name'],
                            "date": '${matchDate.day}.${matchDate.month}.${matchDate.year}',
                          },
                          colors);
                    });
              },
            );
          },
        );
      },
    );
  }

  Widget _buildPastMatchNotification(AppColors colors, ThemeData theme) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('lobbies')
          .where('players', arrayContains: currentUser.uid)
          .snapshots(),
      builder: (context, lobbySnapshot) {
        if (lobbySnapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }
        if (!lobbySnapshot.hasData || lobbySnapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final userLobbies = lobbySnapshot.data!.docs;

        if (userLobbies.isEmpty) {
          return const SizedBox.shrink();
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: userLobbies.length,
          itemBuilder: (context, index) {
            final lobbyDoc = userLobbies[index];
            final lobbyData = lobbyDoc.data() as Map<String, dynamic>;
            final matchId = lobbyData['matchId'];

            if (matchId == null) return const SizedBox.shrink();

            return StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('matches').doc(matchId).snapshots(),
              builder: (context, matchSnapshot) {
                if (!matchSnapshot.hasData) return const SizedBox.shrink();

                final matchData = matchSnapshot.data!.data() as Map<String, dynamic>;
                final matchDate = (matchData['date'] as Timestamp).toDate();
                final startTime = matchData['startTime'] ?? '';
                final timeParts = startTime.split(':');
                final hour = int.parse(timeParts[0]);
                final minute = int.parse(timeParts[1]);

                final matchDateTime = DateTime(matchDate.year, matchDate.month, matchDate.day, hour, minute);

                if (matchDateTime.isAfter(DateTime.now())) {
                  return const SizedBox.shrink();
                }

                final scoreSubmitted = matchData['scores'] != null && (matchData['scores'] as Map<String, dynamic>).containsKey(currentUser.uid);

                if(scoreSubmitted){
                  return const SizedBox.shrink();
                }

                return Card(
                  elevation: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  color: colors.cardBackground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15.0),
                    side: BorderSide(color: colors.accent.withOpacity(0.5), width: 1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Maç Sonucu ve Değerlendirme',
                          style: TextStyle(
                            color: colors.accent,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${lobbyData['name']} maçı için skor ve değerlendirme yapın.',
                          style: TextStyle(
                            color: colors.primaryText,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => _showRatingDialog(matchId, lobbyData['venueId']),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.accent,
                            foregroundColor: colors.avatarBg,
                          ),
                          child: const Text('Değerlendir'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // Değiştirildi: userRating parametresi eklendi
  Widget _buildStatsRow(Map<String, dynamic> stats, double userRating, AppColors colors, ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            "Toplam Maç",
            (stats['totalMatches'] ?? 0).toString(),
            Icons.sports_soccer,
            colors.accent,
            colors,
            theme,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            "Galibiyet",
            (stats['wins'] ?? 0).toString(),
            Icons.emoji_events,
            const Color(0xFFFFD700),
            colors,
            theme,
          ),
        ),
        const SizedBox(width: 12),
        // Goller yerine Reyting kartı eklendi
        Expanded(
          child: _buildStatCard(
            "Reyting",
            userRating.toStringAsFixed(1), // Virgülden sonra 1 basamak
            Icons.star,
            Colors.amber, // Yıldız rengi
            colors,
            theme,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, AppColors colors, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.primaryText.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark ? Colors.black.withOpacity(0.2) : Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: colors.secondaryText,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, AppColors colors) {
    return Row(
      children: [
        Icon(icon, color: colors.accent, size: 24),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: colors.accent,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPastMatchCard(Map<String, dynamic> matchData, AppColors colors) {
    final scoreConfirmed = matchData["scoreConfirmed"] == true;
    final finalScore = matchData["finalScore"] as String?;

    final isWin = matchData["result"] == "win";
    final isDraw = matchData["result"] == "draw";
    final resultColor = isWin
        ? const Color(0xFF4CAF50)
        : isDraw
        ? const Color(0xFFFFA726)
        : const Color(0xFFEF5350);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.primaryText.withOpacity(0.15),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 50,
            decoration: BoxDecoration(
              color: resultColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  matchData["location"] ?? "",
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  matchData["date"] ?? "",
                  style: TextStyle(
                    color: colors.secondaryText,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: resultColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              scoreConfirmed ? finalScore ?? "" : "Skor Bekleniyor",
              style: TextStyle(
                color: resultColor,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommunitySection(BuildContext context, AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.secondaryBackground.withOpacity(0.4),
            colors.avatarBg.withOpacity(0.6),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.primaryText.withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.group, color: colors.accent, size: 28),
              const SizedBox(width: 12),
              Text(
                "Topluluk",
                style: TextStyle(
                  color: colors.accent,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            "Bu hafta 47 yeni maç düzenlendi ve 234 oyuncu sahada!",
            style: TextStyle(
              color: colors.primaryText.withOpacity(0.9),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const MatchFinderScreen()),
                );
              },
              icon: const Icon(Icons.explore),
              label: const Text("KEŞFEDİN"),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.accent,
                side: BorderSide(color: colors.accent, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageCard(ThemeData theme) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: const DecorationImage(
          image: AssetImage('assets/images/resim3.jpg'),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
    );
  }

  void _showRatingDialog(String matchId, String venueId) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final TextEditingController teamAScoreController = TextEditingController();
    final TextEditingController teamBScoreController = TextEditingController();
    double venueRating = 0;
    Map<String, double> playerRatings = {};

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: colors.cardBackground,
              title: Text('Maç Değerlendirmesi', style: TextStyle(color: colors.accent)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Maç Skoru', style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
                    TextField(
                      controller: teamAScoreController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'A Takımı Skoru',
                        labelStyle: TextStyle(color: colors.secondaryText),
                      ),
                      style: TextStyle(color: colors.primaryText),
                    ),
                    TextField(
                      controller: teamBScoreController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'B Takımı Skoru',
                        labelStyle: TextStyle(color: colors.secondaryText),
                      ),
                      style: TextStyle(color: colors.primaryText),
                    ),
                    const SizedBox(height: 24),
                    Text('Mekan Değerlendirmesi', style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return IconButton(
                          icon: Icon(
                            index < venueRating ? Icons.star : Icons.star_border,
                            color: colors.accent,
                          ),
                          onPressed: () {
                            setState(() {
                              venueRating = index + 1.0;
                            });
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: 24),
                    Text('Oyuncu Değerlendirmesi', style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance.collection('matches').doc(matchId).get(),
                      builder: (context, matchSnapshot) {
                        if (!matchSnapshot.hasData) {
                          return Center(child: CircularProgressIndicator(color: colors.accent));
                        }
                        final matchData = matchSnapshot.data!.data() as Map<String, dynamic>? ?? {};
                        final lobbyId = matchData['lobbyId'];
                        if (lobbyId == null) {
                          return const Text('Oyuncular yüklenemedi.');
                        }
                        return FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance.collection('lobbies').doc(lobbyId).get(),
                          builder: (context, lobbySnapshot) {
                            if (!lobbySnapshot.hasData) {
                              return Center(child: CircularProgressIndicator(color: colors.accent));
                            }
                            final lobbyData = lobbySnapshot.data!.data() as Map<String, dynamic>? ?? {};
                            final playerIds = List<String>.from(lobbyData['players'] ?? []);
                            final otherPlayerIds = playerIds.where((id) => id != user!.uid).toList();

                            if (otherPlayerIds.isEmpty) {
                              return Text('Değerlendirilecek başka oyuncu yok.', style: TextStyle(color: colors.secondaryText));
                            }

                            return Column(
                              children: otherPlayerIds.map((playerId) {
                                return _PlayerRatingItem(
                                  playerId: playerId,
                                  onRatingChanged: (rating) {
                                    setState(() {
                                      playerRatings[playerId] = rating;
                                    });
                                  },
                                );
                              }).toList(),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final teamAScore = int.tryParse(teamAScoreController.text);
                    final teamBScore = int.tryParse(teamBScoreController.text);
                    final currentUser = FirebaseAuth.instance.currentUser;

                    if (teamAScore == null || teamBScore == null || currentUser == null) {
                      // Hata mesajı göster
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Lütfen skorları doğru girin.', style: TextStyle(color: colors.primaryText))),
                      );
                      return;
                    }

                    final matchRef = FirebaseFirestore.instance.collection('matches').doc(matchId);
                    final venueRef = FirebaseFirestore.instance.collection('venues').doc(venueId);

                    try {
                      await FirebaseFirestore.instance.runTransaction((transaction) async {
                        final matchSnapshot = await transaction.get(matchRef);
                        final venueSnapshot = await transaction.get(venueRef);
                        final lobbySnapshot = await transaction.get(FirebaseFirestore.instance.collection('lobbies').doc(matchSnapshot.data()!['lobbyId']));

                        if (!matchSnapshot.exists || !venueSnapshot.exists || !lobbySnapshot.exists) {
                          throw Exception("Maç, mekan veya lobi bulunamadı!");
                        }

                        // Skoru güncelle
                        final scores = Map<String, dynamic>.from(matchSnapshot.data()!['scores'] ?? {});
                        scores[currentUser.uid] = {'teamA': teamAScore, 'teamB': teamBScore};
                        transaction.update(matchRef, {'scores': scores});

                        // Mekan puanını güncelle
                        final currentVenueRating = (venueSnapshot.data()!['rating'] ?? 0.0).toDouble();
                        final venueRatingCount = (venueSnapshot.data()!['ratingCount'] ?? 0).toInt();
                        if (venueRating > 0) {
                          final newVenueRating = ((currentVenueRating * venueRatingCount) + venueRating) / (venueRatingCount + 1);
                          transaction.update(venueRef, {
                            'rating': newVenueRating,
                            'ratingCount': venueRatingCount + 1,
                          });
                        }

                        // Oyuncu puanlarını güncelle
                        for (var entry in playerRatings.entries) {
                          final playerId = entry.key;
                          final playerRating = entry.value;
                          final playerRef = FirebaseFirestore.instance.collection('users').doc(playerId);
                          final playerSnapshot = await transaction.get(playerRef);

                          if (playerSnapshot.exists) {
                            final playerData = playerSnapshot.data()!;
                            final currentRating = (playerData['rating'] ?? 0.0).toDouble();
                            final ratingCount = (playerData['ratingCount'] ?? 0).toInt();
                            final newRating = ((currentRating * ratingCount) + playerRating) / (ratingCount + 1);
                            transaction.update(playerRef, {
                              'rating': newRating,
                              'ratingCount': ratingCount + 1,
                            });
                          }
                        }

                        // Skor konsensüsünü kontrol et
                        final updatedScores = Map<String, dynamic>.from(matchSnapshot.data()!['scores'] ?? {});
                        updatedScores[currentUser.uid] = {'teamA': teamAScore, 'teamB': teamBScore};

                        final players = List<String>.from(lobbySnapshot.data()!['players'] ?? []);
                        final playerCount = players.length;

                        if (playerCount == 1) {
                          transaction.update(matchRef, {
                            'finalScore': '$teamAScore-$teamBScore',
                            'scoreConfirmed': true,
                          });
                        } else if (playerCount > 0 && updatedScores.length >= (playerCount / 2).ceil()) {
                          final scoreCounts = <String, int>{};
                          updatedScores.forEach((key, value) {
                            final scoreString = '${value['teamA']}-${value['teamB']}';
                            scoreCounts[scoreString] = (scoreCounts[scoreString] ?? 0) + 1;
                          });

                          String? consensusScore;
                          int maxCount = 0;
                          scoreCounts.forEach((score, count) {
                            if (count > maxCount) {
                              maxCount = count;
                              consensusScore = score;
                            }
                          });

                          if (consensusScore != null && maxCount >= (playerCount / 2).ceil()) {
                            transaction.update(matchRef, {
                              'finalScore': consensusScore,
                              'scoreConfirmed': true,
                            });
                          }
                        }
                      });
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Değerlendirmeniz başarıyla gönderildi!', style: TextStyle(color: colors.primaryText))),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Bir hata oluştu: $e', style: TextStyle(color: colors.primaryText))),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: colors.avatarBg,
                  ),
                  child: const Text('Gönder'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _PlayerRatingItem extends StatefulWidget {
  final String playerId;
  final ValueChanged<double> onRatingChanged;

  const _PlayerRatingItem({
    required this.playerId,
    required this.onRatingChanged,
  });

  @override
  State<_PlayerRatingItem> createState() => _PlayerRatingItemState();
}

class _PlayerRatingItemState extends State<_PlayerRatingItem> {
  double _rating = 5.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(widget.playerId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }
        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final username = userData['username'] ?? 'Bilinmeyen Oyuncu';

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8.0),
          padding: const EdgeInsets.all(12.0),
          decoration: BoxDecoration(
            color: colors.background.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.primaryText.withOpacity(0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(username, style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _rating,
                      min: 1,
                      max: 10,
                      divisions: 9,
                      label: _rating.round().toString(),
                      activeColor: colors.accent,
                      inactiveColor: colors.accent.withOpacity(0.3),
                      onChanged: (newRating) {
                        setState(() {
                          _rating = newRating;
                        });
                        widget.onRatingChanged(newRating);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _rating.round().toString(),
                    style: TextStyle(color: colors.accent, fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}