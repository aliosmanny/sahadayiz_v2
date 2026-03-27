import 'package:flutter/material.dart';
import 'package:sahadayiz2/team.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sahadayiz2/theme/app_theme.dart';
import 'package:sahadayiz2/tournament_lobby_screen.dart';
import 'package:sahadayiz2/leaderboard_screen.dart';
import 'package:sahadayiz2/profile2_screen.dart';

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

class TournamentScreen extends StatefulWidget {
  const TournamentScreen({super.key});

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends State<TournamentScreen> {
  String _selectedCity = 'Kütahya';
  bool _isLoading = false;
  int _currentNavIndex = 1; // Tournaments tab active by default

  Future<void> _generateFixture(String tournamentId) async {
    final tournamentRef = FirebaseFirestore.instance.collection('tournaments').doc(tournamentId);
    final tournamentDoc = await tournamentRef.get();
    final tournamentData = tournamentDoc.data();

    if (tournamentData == null) return;

    final teamIds = List<String>.from(tournamentData['teams'] ?? []);
    teamIds.shuffle();

    final batch = FirebaseFirestore.instance.batch();
    for (int i = 0; i < teamIds.length; i += 2) {
      if (i + 1 < teamIds.length) {
        final matchRef = tournamentRef.collection('matches').doc();
        batch.set(matchRef, {
          'team1Id': teamIds[i],
          'team2Id': teamIds[i + 1],
          'round': 1,
          'winnerId': null,
        });
      }
    }

    batch.update(tournamentRef, {'status': 'matches_generated'});
    await batch.commit();
  }

  Future<void> _joinTournament(String tournamentId, String tournamentName, List<dynamic> teams, int teamCount, double entryFee) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnackBar('Giriş yapman gerekiyor', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final teamsSnapshot = await FirebaseFirestore.instance
          .collection('teams')
          .where('members', arrayContains: user.uid)
          .limit(1)
          .get();

      if (teamsSnapshot.docs.isEmpty) {
        _showSnackBar('Önce bir takım oluşturmalısın', isError: true);
        return;
      }

      final userTeamId = teamsSnapshot.docs.first.id;

      if (teams.contains(userTeamId)) {
        _showSnackBar('Zaten katıldın', isError: true);
        return;
      }

      if (teams.length >= teamCount) {
        _showSnackBar('Turnuva dolu', isError: true);
        return;
      }

      // Check if there's already a pending payment request
      final paymentRef = FirebaseFirestore.instance
          .collection('teams')
          .doc(userTeamId)
          .collection('payments')
          .doc(tournamentId);
          
      final paymentDoc = await paymentRef.get();
      if (paymentDoc.exists) {
        _showSnackBar('Bu turnuva için takımınızın bekleyen bir katılım isteği var.', isError: true);
        return;
      }

      if (entryFee > 0) {
        // Find team's total capacity based on the doc
        final teamDoc = await FirebaseFirestore.instance.collection('teams').doc(userTeamId).get();
        final teamData = teamDoc.data();
        if (teamData == null) {
          _showSnackBar('Takım bilgileri bulunamadı', isError: true);
          return;
        }
        
        final membersList = List<String>.from(teamData['members'] ?? []);
        final membersCount = membersList.length > 0 ? membersList.length : 1;
        final double perPersonFee = entryFee / membersCount;

        // Create the pending payment document
        await paymentRef.set({
          'tournamentId': tournamentId,
          'tournamentName': tournamentName,
          'entryFeeTotal': entryFee,
          'entryFeePerPerson': perPersonFee,
          'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
          'paidMembers': [],
          'requiredMembersCount': membersCount,
          'createdAt': FieldValue.serverTimestamp(),
        });
        
        _showSnackBar('Katılım isteği takıma iletildi! 24 saat içinde ödenmeli.', isError: false);
      } else {
        // Free tournament, join instantly
        final tournamentRef = FirebaseFirestore.instance.collection('tournaments').doc(tournamentId);
        await tournamentRef.update({
          'teams': FieldValue.arrayUnion([userTeamId])
        });

        final updatedTeams = [...teams, userTeamId];
        if (updatedTeams.length == teamCount) {
          await _generateFixture(tournamentId);
        }

        _showSnackBar('Katıldın! 🎉', isError: false);
      }
    } catch (e) {
      _showSnackBar('Bir sorun oldu', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    if (!mounted) return;
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? theme.colorScheme.onError : colors.avatarBg,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: isError ? theme.colorScheme.error : colors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(16),
      ),
    );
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
            _buildHeader(colors),
            _buildCitySelector(colors, theme),
            _buildBanner(colors),
            Expanded(
              child: _buildTournamentsList(colors, theme),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(colors, theme),
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────────────
  Widget _buildHeader(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.cardBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.arrow_back, color: colors.primaryText, size: 20),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Turnuvalar',
                style: TextStyle(
                  color: colors.primaryText,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Takımını seç, şampiyonluğu kap',
                style: TextStyle(
                  color: colors.secondaryText,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── City Selector ───────────────────────────────────────────────────────────
  Widget _buildCitySelector(AppColors colors, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.accent.withOpacity(0.15), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on, color: colors.accent, size: 18),
              const SizedBox(width: 6),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCity,
                  icon: Icon(Icons.keyboard_arrow_down, color: colors.secondaryText, size: 18),
                  dropdownColor: colors.cardBackground,
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  onChanged: (String? newValue) {
                    setState(() => _selectedCity = newValue!);
                  },
                  items: turkishProvinces.map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Banner ──────────────────────────────────────────────────────────────────
  Widget _buildBanner(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 160,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/turnuva.jpg',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: colors.cardBackground,
                  child: Center(
                    child: Icon(Icons.emoji_events, color: colors.accent, size: 52),
                  ),
                ),
              ),
              // Gradient overlay
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.3),
                      Colors.black.withOpacity(0.75),
                    ],
                  ),
                ),
              ),
              // Text on banner
              Positioned(
                left: 18,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: colors.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'ÖZEL',
                        style: TextStyle(
                          color: colors.avatarBg,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Yaz Kupası 2024',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'Kayıt 3 gün içinde sona eriyor',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Tournaments List ─────────────────────────────────────────────────────────
  Widget _buildTournamentsList(AppColors colors, ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tournaments')
          .where('city', isEqualTo: _selectedCity)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: colors.accent, strokeWidth: 2.5),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, color: theme.colorScheme.error, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    'Bir hata oluştu',
                    style: TextStyle(color: colors.primaryText, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, color: colors.secondaryText, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    'Henüz turnuva yok',
                    style: TextStyle(
                      color: colors.primaryText,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$_selectedCity\'de turnuva bulunamadı',
                    style: TextStyle(color: colors.secondaryText, fontSize: 14),
                  ),
                ],
              ),
            ),
          );
        }

        final now = DateTime.now();
        final tournaments = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final endDate = (data['endDate'] as Timestamp?)?.toDate();
          if (endDate == null) return true; // If no end date, keep it visible
          // Hide if endDate is before today (e.g. yesterday)
          return endDate.isAfter(now.subtract(const Duration(days: 1)));
        }).toList();

        if (tournaments.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, color: colors.secondaryText, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    'Aktif turnuva bulunamadı',
                    style: TextStyle(
                      color: colors.primaryText,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          itemCount: tournaments.length,
          itemBuilder: (context, index) {
            final tournamentDoc = tournaments[index];
            final tournamentData = tournamentDoc.data() as Map<String, dynamic>;
            return _buildTournamentCard(
              context,
              tournamentDoc.id,
              tournamentData,
              colors,
              theme,
            );
          },
        );
      },
    );
  }

  // ─── Tournament Card ──────────────────────────────────────────────────────────
  Widget _buildTournamentCard(
      BuildContext context,
      String tournamentId,
      Map<String, dynamic> tournamentData,
      AppColors colors,
      ThemeData theme,
      ) {
    final name = tournamentData['name'] ?? 'İsimsiz Turnuva';
    final venue = tournamentData['venueName'] ?? 'Belirtilmemiş';
    final teams = tournamentData['teams'] as List<dynamic>? ?? [];
    final teamCount = tournamentData['teamCount'] as int? ?? 0;
    final isFull = teams.length >= teamCount;
    final progress = teamCount > 0 ? teams.length / teamCount : 0.0;
    final entryFee = (tournamentData['entryFee'] as num?)?.toDouble() ?? 0.0;

    final startDate = (tournamentData['startDate'] as Timestamp?)?.toDate();
    final endDate = (tournamentData['endDate'] as Timestamp?)?.toDate();
    final registrationDate = (tournamentData['registrationDate'] as Timestamp?)?.toDate();

    final Color statusColor = isFull ? theme.colorScheme.error : colors.accent;
    final String statusLabel = isFull ? 'DOLU' : 'AKTİF';

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TournamentLobbyScreen(
              tournamentId: tournamentId,
              tournamentName: name,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colors.primaryText.withOpacity(0.06),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.accent.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.emoji_events, color: colors.accent, size: 26),
                ),
                const SizedBox(width: 14),
                // Title + venue
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          color: colors.primaryText,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.place_outlined, color: colors.secondaryText, size: 13),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              venue,
                              style: TextStyle(color: colors.secondaryText, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (startDate != null && endDate != null)
                        Row(
                          children: [
                            Icon(Icons.calendar_month, color: colors.secondaryText, size: 13),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                '${startDate.day}.${startDate.month}.${startDate.year} - ${endDate.day}.${endDate.month}.${endDate.year}',
                                style: TextStyle(color: colors.secondaryText, fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      if (registrationDate != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Row(
                            children: [
                              Icon(Icons.timer_outlined, color: colors.secondaryText, size: 13),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  'Son Kayıt: ${registrationDate.day}.${registrationDate.month}.${registrationDate.year}',
                                  style: TextStyle(color: colors.secondaryText, fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: statusColor.withOpacity(0.25), width: 1),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Progress section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Katılan Takımlar',
                  style: TextStyle(color: colors.secondaryText, fontSize: 12, fontWeight: FontWeight.w500),
                ),
                Text(
                  '${teams.length}/$teamCount',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: colors.primaryText.withOpacity(0.08),
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                minHeight: 6,
              ),
            ),

            // Join button (only if not full)
            if (!isFull) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : () => _joinTournament(tournamentId, name, teams, teamCount, entryFee),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: colors.avatarBg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: colors.avatarBg),
                  )
                      : Text(
                    'Katıl',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: colors.avatarBg,
                    ),
                  ),
                ),
              ),
              if (entryFee > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(
                    child: Text(
                      'Katılım Ücreti: $entryFee ₺',
                      style: TextStyle(
                        color: colors.primaryText,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── Bottom Navigation Bar ───────────────────────────────────────────────────
  Widget _buildBottomNavBar(AppColors colors, ThemeData theme) {
    final items = [
      _NavItem(icon: Icons.groups_outlined, activeIcon: Icons.groups, label: 'Takımlarım'),
      _NavItem(icon: Icons.emoji_events_outlined, activeIcon: Icons.emoji_events, label: 'Turnuvalar'),
      _NavItem(icon: Icons.leaderboard_outlined, activeIcon: Icons.leaderboard, label: 'Sıralama'),
      _NavItem(icon: Icons.account_circle_outlined, activeIcon: Icons.account_circle, label: 'Profil'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.95),
        border: Border(
          top: BorderSide(color: colors.primaryText.withOpacity(0.08), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isActive = _currentNavIndex == index;

              return GestureDetector(
                onTap: () {
                  if (index == 1) return; // Zaten Turnuvalar ekranındayız
                  
                  Widget nextScreen;
                  if (index == 0) {
                    nextScreen = const TurnuvaScreen(); // Takımlarım
                  } else if (index == 2) {
                    nextScreen = const LeaderboardScreen(); // Sıralama
                  } else if (index == 3) {
                    nextScreen = const Profile2Screen(); // Profil
                  } else {
                    return;
                  }
                  
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => nextScreen),
                  );
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isActive ? colors.accent.withOpacity(0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isActive ? item.activeIcon : item.icon,
                        color: isActive ? colors.accent : colors.secondaryText,
                        size: 24,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        style: TextStyle(
                          color: isActive ? colors.accent : colors.secondaryText,
                          fontSize: 10,
                          fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ─── Nav Item Model ───────────────────────────────────────────────────────────
class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}