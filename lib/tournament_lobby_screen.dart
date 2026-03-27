import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sahadayiz2/theme/app_theme.dart';

class TournamentLobbyScreen extends StatefulWidget {
  final String tournamentId;
  final String tournamentName;
  final bool isAdmin;

  const TournamentLobbyScreen({
    super.key,
    required this.tournamentId,
    required this.tournamentName,
    this.isAdmin = false,
  });

  @override
  State<TournamentLobbyScreen> createState() => _TournamentLobbyScreenState();
}

class _TournamentLobbyScreenState extends State<TournamentLobbyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _drawFixture(List<String> teamIds) async {
    final teams = List<String>.from(teamIds);
    teams.shuffle();

    final batch = FirebaseFirestore.instance.batch();
    for (int i = 0; i < teams.length; i += 2) {
      if (i + 1 < teams.length) {
        final matchRef = FirebaseFirestore.instance
            .collection('tournaments')
            .doc(widget.tournamentId)
            .collection('matches')
            .doc();
        batch.set(matchRef, {
          'team1Id': teams[i],
          'team2Id': teams[i + 1],
          'round': 1,
        });
      }
    }
    await batch.commit();

    if (mounted) {
      final colors = Theme.of(context).extension<AppColors>()!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Fikstür çekildi! 🎉'),
          backgroundColor: colors.accent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
    }
  }

  Future<void> _checkForNextRound() async {
    final matchesSnapshot = await FirebaseFirestore.instance
        .collection('tournaments')
        .doc(widget.tournamentId)
        .collection('matches')
        .get();

    final matches = matchesSnapshot.docs;
    if (matches.isEmpty) return;

    final rounds = <int, List<QueryDocumentSnapshot>>{};
    for (final match in matches) {
      final matchData = match.data() as Map<String, dynamic>?;
      if (matchData != null && matchData.containsKey('round')) {
        final round = matchData['round'] as int;
        rounds[round] ??= [];
        rounds[round]!.add(match);
      }
    }

    if (rounds.isEmpty) return;

    final latestRound = rounds.keys.reduce((a, b) => a > b ? a : b);
    final latestRoundMatches = rounds[latestRound]!;

    final allCompleted = latestRoundMatches.every((match) {
      final data = match.data() as Map<String, dynamic>?;
      return data != null && data.containsKey('winnerId');
    });

    if (allCompleted) {
      final winners = latestRoundMatches
          .map((match) {
        final data = match.data() as Map<String, dynamic>?;
        return data?['winnerId'] as String?;
      })
          .whereType<String>()
          .toList();

      if (winners.length == 2 && !rounds.containsKey(latestRound + 1)) {
        await FirebaseFirestore.instance
            .collection('tournaments')
            .doc(widget.tournamentId)
            .collection('matches')
            .add({
          'team1Id': winners[0],
          'team2Id': winners[1],
          'round': latestRound + 1,
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(colors),
            _buildSegmentedControl(colors),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildBracketView(colors),
                  _buildTeamsView(colors),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.accent.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.arrow_back, color: colors.accent, size: 20),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  widget.tournamentName,
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('tournaments')
                      .doc(widget.tournamentId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || !snapshot.data!.exists) {
                      return const SizedBox.shrink();
                    }
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    final startDate = (data['startDate'] as Timestamp?)?.toDate();
                    final endDate = (data['endDate'] as Timestamp?)?.toDate();

                    if (startDate != null && endDate != null) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '${startDate.day}.${startDate.month}.${startDate.year} - ${endDate.day}.${endDate.month}.${endDate.year}',
                          style: TextStyle(
                            color: colors.secondaryText,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
                Text(
                  'TURNUVA LOBİSİ',
                  style: TextStyle(
                    color: colors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.accent.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.emoji_events, color: colors.accent, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedControl(AppColors colors) {
    final isMatchesSelected = _tabController.index == 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          children: [
            _segmentButton(
              label: 'Eşleşmeler',
              isActive: isMatchesSelected,
              colors: colors,
              onTap: () => _tabController.animateTo(0),
            ),
            _segmentButton(
              label: 'Takımlar',
              isActive: !isMatchesSelected,
              colors: colors,
              onTap: () => _tabController.animateTo(1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segmentButton({
    required String label,
    required bool isActive,
    required AppColors colors,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? colors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: isActive
                ? [
              BoxShadow(
                color: colors.accent.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isActive ? colors.avatarBg : colors.secondaryText,
              fontSize: 14,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBracketView(AppColors colors) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tournaments')
          .doc(widget.tournamentId)
          .snapshots(),
      builder: (context, tournamentSnapshot) {
        if (tournamentSnapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: colors.accent, strokeWidth: 2.5),
          );
        }

        if (!tournamentSnapshot.hasData || !tournamentSnapshot.data!.exists) {
          return Center(
            child: Text(
              'Turnuva bulunamadı',
              style: TextStyle(color: colors.secondaryText),
            ),
          );
        }

        final tournamentData =
        tournamentSnapshot.data!.data() as Map<String, dynamic>;
        final List<String> teamIds =
        List<String>.from(tournamentData['teams'] ?? []);
        final int teamCount = tournamentData['teamCount'] ?? 0;

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('tournaments')
              .doc(widget.tournamentId)
              .collection('matches')
              .orderBy('round')
              .snapshots(),
          builder: (context, matchSnapshot) {
            if (matchSnapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: colors.accent, strokeWidth: 2.5),
              );
            }

            final matchDocs = matchSnapshot.data?.docs ?? [];

            if (matchDocs.isEmpty) {
              return _buildEmptyBracket(colors, teamIds, teamCount);
            }

            return _buildBracket(colors, matchDocs);
          },
        );
      },
    );
  }

  Widget _buildEmptyBracket(
      AppColors colors,
      List<String> teamIds,
      int teamCount,
      ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: colors.accent.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.lock_outline, color: colors.accent, size: 56),
            ),
            const SizedBox(height: 24),
            Text(
              'Fikstür Hazır Değil',
              style: TextStyle(
                color: colors.primaryText,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              teamIds.length == teamCount
                  ? 'Turnuva dolu! Admin fikstürü çekebilir.'
                  : 'Turnuva dolduğunda eşleşmeler başlayacak.\n${teamIds.length}/$teamCount takım katıldı.',
              style: TextStyle(
                color: colors.secondaryText,
                fontSize: 14,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (widget.isAdmin && teamIds.length == teamCount) ...[
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: () => _drawFixture(teamIds),
                icon: const Icon(Icons.shuffle),
                label: const Text('Fikstür Çek'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: colors.avatarBg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  elevation: 0,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBracket(
      AppColors colors,
      List<QueryDocumentSnapshot> matchDocs,
      ) {
    final rounds = <int, List<QueryDocumentSnapshot>>{};
    for (final match in matchDocs) {
      final matchData = match.data() as Map<String, dynamic>? ?? {};
      final round = matchData['round'] as int? ?? 0;
      if (round > 0) {
        rounds[round] ??= [];
        rounds[round]!.add(match);
      }
    }

    if (rounds.isEmpty) {
      return Center(
        child: Text(
          'Maç bulunamadı',
          style: TextStyle(color: colors.secondaryText),
        ),
      );
    }

    final maxRound = rounds.keys.reduce((a, b) => a > b ? a : b);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(maxRound, (index) {
          final roundNumber = index + 1;
          final roundMatches = rounds[roundNumber] ?? [];
          return _buildRoundColumn(colors, roundNumber, roundMatches, maxRound);
        }),
      ),
    );
  }

  Widget _buildRoundColumn(
      AppColors colors,
      int roundNumber,
      List<QueryDocumentSnapshot> matches,
      int maxRound,
      ) {
    String roundName;
    if (roundNumber == maxRound && maxRound > 1) {
      roundName = 'FİNAL';
    } else if (roundNumber == maxRound - 1 && maxRound > 2) {
      roundName = 'YARI FİNAL';
    } else if (roundNumber == maxRound - 2 && maxRound > 3) {
      roundName = 'ÇEYREK FİNAL';
    } else {
      roundName = '$roundNumber. TUR';
    }

    const double matchCardUnit = 152.0;
    final double spaceBetweenMatches =
        matchCardUnit * (1 << (roundNumber - 1));
    final double topOffset =
    roundNumber > 1 ? (spaceBetweenMatches - matchCardUnit) / 2 : 0;

    final bool isLockedRound = matches.isEmpty;

    return Container(
      margin: const EdgeInsets.only(right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: colors.accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: colors.accent.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Text(
              roundName,
              style: TextStyle(
                color: colors.accent,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (isLockedRound)
            Container(
              width: 240,
              height: 120,
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: colors.primaryText.withOpacity(0.12),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline,
                    color: colors.secondaryText.withOpacity(0.4),
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'SONUÇLAR BEKLENİYOR',
                    style: TextStyle(
                      color: colors.secondaryText.withOpacity(0.4),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (topOffset > 0) SizedBox(height: topOffset),
            Column(
              children: matches.asMap().entries.map((entry) {
                final index = entry.key;
                final matchDoc = entry.value;
                final matchData = matchDoc.data() as Map<String, dynamic>;

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index < matches.length - 1
                        ? spaceBetweenMatches - matchCardUnit
                        : 0,
                  ),
                  child: _BracketMatchCard(
                    matchData: matchData,
                    matchId: matchDoc.id,
                    tournamentId: widget.tournamentId,
                    isAdmin: widget.isAdmin,
                    onScoreSaved: _checkForNextRound,
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTeamsView(AppColors colors) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tournaments')
          .doc(widget.tournamentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: colors.accent, strokeWidth: 2.5),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Center(
            child: Text(
              'Turnuva bulunamadı',
              style: TextStyle(color: colors.secondaryText),
            ),
          );
        }

        final tournamentData = snapshot.data!.data() as Map<String, dynamic>;
        final List<String> teamIds =
        List<String>.from(tournamentData['teams'] ?? []);

        return _buildTeamList(teamIds, colors);
      },
    );
  }

  Widget _buildTeamList(List<String> teamIds, AppColors colors) {
    if (teamIds.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.groups_outlined, color: colors.secondaryText, size: 64),
            const SizedBox(height: 16),
            Text(
              'Henüz takım yok',
              style: TextStyle(
                color: colors.primaryText,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Takımlar katıldıkça burada görünecek',
              style: TextStyle(color: colors.secondaryText, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return FutureBuilder<List<DocumentSnapshot>>(
      future: _fetchTeams(teamIds),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: colors.accent, strokeWidth: 2.5),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Text(
              'Takım bilgileri yüklenemedi',
              style: TextStyle(color: colors.secondaryText),
            ),
          );
        }

        final teamDocs = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          itemCount: teamDocs.length,
          itemBuilder: (context, index) {
            final teamData = teamDocs[index].data() as Map<String, dynamic>;
            return _buildTeamCard(colors, teamData, index);
          },
        );
      },
    );
  }

  Widget _buildTeamCard(
      AppColors colors,
      Map<String, dynamic> teamData,
      int index,
      ) {
    final teamName = teamData['name'] as String? ?? 'Bilinmeyen Takım';
    final rating =
        (teamData['averageRating'] as num?)?.toStringAsFixed(1) ?? 'N/A';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.primaryText.withOpacity(0.06),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  color: colors.accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teamName,
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(Icons.star_rounded, color: colors.accent, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'Rating: $rating',
                      style: TextStyle(
                        color: colors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right,
            color: colors.secondaryText.withOpacity(0.4),
            size: 20,
          ),
        ],
      ),
    );
  }

  Future<List<DocumentSnapshot>> _fetchTeams(List<String> teamIds) async {
    if (teamIds.isEmpty) return [];
    final querySnapshot = await FirebaseFirestore.instance
        .collection('teams')
        .where(FieldPath.documentId, whereIn: teamIds)
        .get();
    return querySnapshot.docs;
  }
}

class _BracketMatchCard extends StatefulWidget {
  final Map<String, dynamic> matchData;
  final String matchId;
  final String tournamentId;
  final bool isAdmin;
  final Future<void> Function() onScoreSaved;

  const _BracketMatchCard({
    required this.matchData,
    required this.matchId,
    required this.tournamentId,
    required this.isAdmin,
    required this.onScoreSaved,
  });

  @override
  _BracketMatchCardState createState() => _BracketMatchCardState();
}

class _BracketMatchCardState extends State<_BracketMatchCard> {
  late TextEditingController _score1Controller;
  late TextEditingController _score2Controller;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _score1Controller =
        TextEditingController(text: widget.matchData['score1']?.toString());
    _score2Controller =
        TextEditingController(text: widget.matchData['score2']?.toString());
  }

  @override
  void didUpdateWidget(_BracketMatchCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.matchData['score1'] != oldWidget.matchData['score1']) {
      _score1Controller.text = widget.matchData['score1']?.toString() ?? '';
    }
    if (widget.matchData['score2'] != oldWidget.matchData['score2']) {
      _score2Controller.text = widget.matchData['score2']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _score1Controller.dispose();
    _score2Controller.dispose();
    super.dispose();
  }

  Future<void> _saveScore() async {
    final score1 = int.tryParse(_score1Controller.text);
    final score2 = int.tryParse(_score2Controller.text);

    if (score1 == null || score2 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Geçerli bir skor gir')),
      );
      return;
    }

    String? winnerId;
    if (score1 > score2) {
      winnerId = widget.matchData['team1Id'] as String?;
    } else if (score2 > score1) {
      winnerId = widget.matchData['team2Id'] as String?;
    }

    await FirebaseFirestore.instance
        .collection('tournaments')
        .doc(widget.tournamentId)
        .collection('matches')
        .doc(widget.matchId)
        .update({
      'score1': score1,
      'score2': score2,
      'winnerId': winnerId,
    });

    await widget.onScoreSaved();

    if (mounted) {
      setState(() => _isExpanded = false);
      final colors = Theme.of(context).extension<AppColors>()!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Skor kaydedildi! ⚽'),
          backgroundColor: colors.accent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final team1Id = widget.matchData['team1Id'] as String;
    final team2Id = widget.matchData['team2Id'] as String;
    final winnerId = widget.matchData['winnerId'] as String?;

    return GestureDetector(
      onTap: () {
        if (widget.isAdmin && winnerId == null) {
          setState(() => _isExpanded = !_isExpanded);
        }
      },
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: winnerId != null
                ? colors.accent.withOpacity(0.3)
                : colors.primaryText.withOpacity(0.08),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTeamRow(
              team1Id,
              colors,
              score: widget.matchData['score1'] as int?,
              isWinner: winnerId == team1Id,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(
                color: colors.primaryText.withOpacity(0.08),
                height: 1,
              ),
            ),
            _buildTeamRow(
              team2Id,
              colors,
              score: widget.matchData['score2'] as int?,
              isWinner: winnerId == team2Id,
            ),
            if (widget.matchData['scheduledAt'] != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Divider(
                  color: colors.primaryText.withOpacity(0.06),
                  height: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.matchData['scheduledAt'] as String,
                style: TextStyle(
                  color: colors.secondaryText,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (_isExpanded && widget.isAdmin && winnerId == null) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildScoreInput(_score1Controller, colors),
                  Text(
                    '-',
                    style: TextStyle(
                      color: colors.primaryText,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  _buildScoreInput(_score2Controller, colors),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveScore,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: colors.avatarBg,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Kaydet',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colors.avatarBg,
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

  Widget _buildScoreInput(TextEditingController controller, AppColors colors) {
    return SizedBox(
      width: 52,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: colors.primaryText,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          filled: true,
          fillColor: colors.background.withOpacity(0.5),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildTeamRow(
      String teamId,
      AppColors colors, {
        int? score,
        bool isWinner = false,
      }) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('teams').doc(teamId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return SizedBox(
            height: 32,
            child: Center(
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.accent,
                ),
              ),
            ),
          );
        }

        final teamData = snapshot.data!.data() as Map<String, dynamic>?;
        final teamName = teamData?['name'] as String? ?? 'Bilinmiyor';

        return Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: isWinner
                    ? colors.accent.withOpacity(0.15)
                    : colors.background.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  teamName.isNotEmpty ? teamName[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: isWinner ? colors.accent : colors.secondaryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                teamName,
                style: TextStyle(
                  color: isWinner
                      ? colors.accent
                      : colors.primaryText.withOpacity(0.85),
                  fontSize: 13,
                  fontWeight: isWinner ? FontWeight.w800 : FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isWinner
                    ? colors.accent.withOpacity(0.18)
                    : colors.background.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  score != null ? score.toString() : '-',
                  style: TextStyle(
                    color: isWinner ? colors.accent : colors.secondaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}