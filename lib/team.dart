import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sahadayiz2/theme/app_theme.dart';
import 'dart:math';

import 'dart:async';

//-*-*-*-*-*-*-*-*-*-*-*-* MODELS *-*-*-*-*-*-*-*-*-*-*-*//
class Team {
  final String id;
  final String name;
  final String city;
  final Color color1;
  final Color color2;
  final List<String> members;
  final String captainId;
  final double averageRating;
  final int rank;

  Team({
    required this.id,
    required this.name,
    required this.city,
    required this.color1,
    required this.color2,
    required this.members,
    required this.captainId,
    this.averageRating = 0.0,
    this.rank = 0,
  });

  factory Team.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Team(
      id: doc.id,
      name: data['name'] ?? '',
      city: data['city'] ?? '',
      color1: Color(data['color1']),
      color2: Color(data['color2']),
      members: List<String>.from(data['members'] ?? []),
      captainId: data['captainId'] ?? '',
      averageRating: (data['averageRating'] ?? 0.0).toDouble(),
      rank: (data['rank'] ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'city': city,
      'color1': color1.value,
      'color2': color2.value,
      'members': members,
      'captainId': captainId,
      'averageRating': averageRating,
      'rank': rank,
    };
  }
}

//-*-*-*-*-*-*-*-*-*-*-*-* SCREENS *-*-*-*-*-*-*-*-*-*-*-*//
class TurnuvaScreen extends StatefulWidget {
  const TurnuvaScreen({super.key});

  @override
  State<TurnuvaScreen> createState() => _TurnuvaScreenState();
}

class _TurnuvaScreenState extends State<TurnuvaScreen> {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Takımlarım'),
        backgroundColor: colors.background,
        elevation: 0,
      ),
      body: user == null
          ? Center(child: Text('Takımlarınızı görmek için giriş yapın.', style: TextStyle(color: colors.primaryText)))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('teams').where('members', arrayContains: user.uid).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(color: colors.accent));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      'Henüz bir takımınız yok.\nYeni bir takım oluşturun!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.secondaryText, fontSize: 16),
                    ),
                  );
                }
                final teams = snapshot.data!.docs.map((doc) => Team.fromFirestore(doc)).toList();
                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: teams.length,
                  itemBuilder: (context, index) {
                    final team = teams[index];
                    return Card(
                      color: colors.cardBackground,
                      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      child: ListTile(
                        leading: TeamLogo(color1: team.color1, color2: team.color2, size: 50),
                        title: Text(team.name, style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
                        subtitle: Text(team.city, style: TextStyle(color: colors.secondaryText)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(team.averageRating.toStringAsFixed(2), style: TextStyle(color: colors.primaryText)),
                          ],
                        ),
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (context) => TeamDetailsScreen(team: team),
                          ));
                        },
                      ),
                    );
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(MaterialPageRoute(
            builder: (context) => const CreateTeamScreen(),
          ));
        },
        backgroundColor: colors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class CreateTeamScreen extends StatelessWidget {
  const CreateTeamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Yeni Takım Oluştur'),
        backgroundColor: colors.background,
        elevation: 0,
      ),
      body: CreateTeamForm(onTeamCreated: (team) {
        Navigator.of(context).pop();
      }),
    );
  }
}
class TeamDetailsScreen extends StatefulWidget {
  final Team team;

  const TeamDetailsScreen({super.key, required this.team});

  @override
  State<TeamDetailsScreen> createState() => _TeamDetailsScreenState();
}

class _TeamDetailsScreenState extends State<TeamDetailsScreen> {
  final _inviteUsernameController = TextEditingController();
  bool _isLoadingInvite = false;
  late final Stream<DocumentSnapshot> _teamStream;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _teamStream = FirebaseFirestore.instance.collection('teams').doc(widget.team.id).snapshots();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    _cleanupExpiredPayments();
  }

  Future<void> _cleanupExpiredPayments() async {
    try {
      final paymentsSnap = await FirebaseFirestore.instance
          .collection('teams')
          .doc(widget.team.id)
          .collection('payments')
          .get();

      final now = DateTime.now();
      for (final doc in paymentsSnap.docs) {
        final data = doc.data();
        final expiresAt = (data['expiresAt'] as Timestamp?)?.toDate();
        if (expiresAt != null && expiresAt.isBefore(now)) {
          final paidMembers = List<String>.from(data['paidMembers'] ?? []);
          final perPersonFee = (data['entryFeePerPerson'] as num?)?.toDouble() ?? 0.0;
          
          final batch = FirebaseFirestore.instance.batch();
          for (final uid in paidMembers) {
            final userRef = FirebaseFirestore.instance.collection('users').doc(uid);
            batch.update(userRef, {'balance': FieldValue.increment(perPersonFee)});
          }
          batch.delete(doc.reference);
          await batch.commit();
        }
      }
    } catch (e) {
      debugPrint('Error cleaning up expired payments: $e');
    }
  }

  @override
  void dispose() {
    _inviteUsernameController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _deleteTeam(BuildContext context) async {
    final bool? confirmed = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Takımı Sil'),
        content: const Text('Bu takımı silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('İptal')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Sil')),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance.collection('teams').doc(widget.team.id).delete();
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Takım silinirken bir hata oluştu: $e')),
          );
        }
      }
    }
  }

  Future<void> _searchAndInviteUserToTeam() async {
    final username = _inviteUsernameController.text.trim();
    if (username.isEmpty) return;

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    setState(() => _isLoadingInvite = true);

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: username)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final userDoc = querySnapshot.docs.first;
        final userId = userDoc.id;

        if (userId == currentUser.uid) {
          _showErrorSnackBar('Kendinizi davet edemezsiniz.');
        } else if (widget.team.members.contains(userId)) {
          _showErrorSnackBar('Bu kullanıcı zaten takımınızda.');
        } else {
          // Check if invite already sent recently (optional enhancement)
          final existingInvite = await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('invites')
              .where('teamId', isEqualTo: widget.team.id)
              .get();
              
          if (existingInvite.docs.isNotEmpty) {
             _showErrorSnackBar('Bu kullanıcıya zaten davet gönderilmiş.');
             return;
          }

          final currentUsername = await _getCurrentUsername(currentUser.uid);

          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('invites')
              .add({
            'type': 'team',
            'teamId': widget.team.id,
            'teamName': widget.team.name,
            'invitedBy': currentUsername,
            'timestamp': FieldValue.serverTimestamp(),
          });

          _inviteUsernameController.clear();
          FocusScope.of(context).unfocus();
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Davet başarıyla gönderildi!'),
                backgroundColor: Colors.green,
              ),
            );
          }
        }
      } else {
        _showErrorSnackBar('Kullanıcı bulunamadı.');
      }
    } catch (e) {
      _showErrorSnackBar('Hata oluştu: $e');
    } finally {
      setState(() => _isLoadingInvite = false);
    }
  }
  
  Future<String> _getCurrentUsername(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      return doc.data()?['username'] ?? 'Bir takım kaptanı';
    } catch (e) {
      return 'Kaptan';
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: theme.colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildPendingPayments(AppColors colors, Team currentTeam) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('teams')
          .doc(currentTeam.id)
          .collection('payments')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data!.docs;
        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return _buildPaymentCard(colors, currentTeam, doc.id, data);
          }).toList(),
        );
      },
    );
  }

  Widget _buildPaymentCard(AppColors colors, Team team, String paymentId, Map<String, dynamic> data) {
    final tournamentName = data['tournamentName'] ?? 'Bilinmeyen Turnuva';
    final perPersonFee = (data['entryFeePerPerson'] as num?)?.toDouble() ?? 0.0;
    final expiresAt = (data['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final paidMembers = List<String>.from(data['paidMembers'] ?? []);
    final requiredCount = data['requiredMembersCount'] as int? ?? team.members.length;

    final now = DateTime.now();
    final isExpired = expiresAt.isBefore(now);
    final durationLeft = expiresAt.difference(now);
    
    final currentUser = FirebaseAuth.instance.currentUser;
    final hasPaid = currentUser != null && paidMembers.contains(currentUser.uid);
    final isTeamMember = currentUser != null && team.members.contains(currentUser.uid);
    
    String timeLeftStr = '';
    if (!isExpired) {
      final hours = durationLeft.inHours;
      final minutes = durationLeft.inMinutes.remainder(60);
      timeLeftStr = '$hours saat $minutes dk';
    } else {
      timeLeftStr = 'Süresi Doldu';
    }

    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.accent.withOpacity(0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withOpacity(0.1),
            blurRadius: 15,
            spreadRadius: 1,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: colors.accent, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Turnuva Katılım İsteği',
                      style: TextStyle(color: colors.accent, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      tournamentName,
                      style: TextStyle(color: colors.primaryText, fontSize: 18, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isExpired ? colors.secondaryText.withOpacity(0.2) : colors.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  timeLeftStr,
                  style: TextStyle(
                    color: isExpired ? colors.secondaryText : colors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Ödeme Durumu (${paidMembers.length}/$requiredCount)',
            style: TextStyle(color: colors.secondaryText, fontSize: 13),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: requiredCount > 0 ? paidMembers.length / requiredCount : 0,
              backgroundColor: colors.background,
              valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 16),
          if (!hasPaid && !isExpired && isTeamMember)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _payTournamentFee(paymentId, tournamentName, data, team),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: colors.avatarBg,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: Text(
                  'Payını Öde (${perPersonFee.toStringAsFixed(1)} ₺)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: colors.avatarBg),
                ),
              ),
            )
          else if (hasPaid && !isExpired)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.withOpacity(0.5)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 20),
                  SizedBox(width: 8),
                  Text('Ödemenizi Yaptınız', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _payTournamentFee(String paymentId, String tournamentName, Map<String, dynamic> data, Team team) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final perPersonFee = (data['entryFeePerPerson'] as num?)?.toDouble() ?? 0.0;
    final requiredCount = data['requiredMembersCount'] as int? ?? team.members.length;
    final tournamentId = data['tournamentId'] as String;

    try {
      final userRef = FirebaseFirestore.instance.collection('users').doc(currentUser.uid);
      final paymentRef = FirebaseFirestore.instance.collection('teams').doc(team.id).collection('payments').doc(paymentId);
      final tournamentRef = FirebaseFirestore.instance.collection('tournaments').doc(tournamentId);

      bool tournamentJoined = false;

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final userDoc = await transaction.get(userRef);
        final paymentDoc = await transaction.get(paymentRef);

        if (!userDoc.exists || !paymentDoc.exists) {
          throw Exception('Kayıt bulunamadı!');
        }

        final balance = (userDoc.data()?['balance'] as num?)?.toDouble() ?? 0.0;
        if (balance < perPersonFee) {
          throw Exception('Yetersiz bakiye. Kendi payınız olan $perPersonFee ₺ bakiyenizde bulunmuyor.');
        }

        final List<String> paidMembers = List<String>.from(paymentDoc.data()?['paidMembers'] ?? []);
        if (paidMembers.contains(currentUser.uid)) {
          throw Exception('Zaten ödeme yaptınız.');
        }

        // Deduct balance
        transaction.update(userRef, {'balance': FieldValue.increment(-perPersonFee)});

        paidMembers.add(currentUser.uid);
        
        if (paidMembers.length >= requiredCount) {
          // Everyone paid! Delete the pending payment, arrayUnion team, and join the tournament real.
          transaction.delete(paymentRef);
          transaction.update(tournamentRef, {
            'teams': FieldValue.arrayUnion([team.id])
          });
          tournamentJoined = true;
        } else {
          // Just update payment progress
          transaction.update(paymentRef, {'paidMembers': paidMembers});
        }
      });

      if (mounted) {
        if (tournamentJoined) {
          // Check if tournament is full and generate fixture if necessary
          final tournamentDoc = await tournamentRef.get();
          if (tournamentDoc.exists) {
            final tData = tournamentDoc.data()!;
            final tTeams = List<dynamic>.from(tData['teams'] ?? []);
            final expectedTeamCount = tData['teamCount'] as int? ?? 0;
            if (tTeams.length >= expectedTeamCount && expectedTeamCount > 0) {
              await _generateFixture(tournamentId, tournamentRef, tTeams);
            }
          }
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tebrikler! Takım parası tamamlandı ve turnuvaya katılındı! 🎉')));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payınız başarıyla ödendi. Diğer üyelerin ödemesi bekleniyor...')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: ${e.toString().replaceAll('Exception: ', '')}')));
      }
    }
  }

  Future<void> _generateFixture(String tournamentId, DocumentReference tournamentRef, List<dynamic> tTeams) async {
    final teamIds = List<String>.from(tTeams);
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final bool isCaptain = FirebaseAuth.instance.currentUser?.uid == widget.team.captainId;

    return StreamBuilder<DocumentSnapshot>(
      stream: _teamStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: colors.background,
            appBar: AppBar(backgroundColor: colors.background, elevation: 0),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.data!.exists) {
          return Scaffold(
            backgroundColor: colors.background,
            appBar: AppBar(backgroundColor: colors.background, elevation: 0),
            body: Center(child: Text("Takım bulunamadı veya silinmiş.", style: TextStyle(color: colors.primaryText))),
          );
        }

        final currentTeam = Team.fromFirestore(snapshot.data!);

        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            title: Text(currentTeam.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24)),
            backgroundColor: colors.background,
            elevation: 0,
            centerTitle: true,
            actions: [
              if(isCaptain)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _deleteTeam(context),
                )
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.cardBackground, colors.background],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.accent.withOpacity(0.3)),
                    boxShadow: [
                      BoxShadow(color: colors.accent.withOpacity(0.1), blurRadius: 20, spreadRadius: 2)
                    ]
                  ),
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      TeamLogo(color1: currentTeam.color1, color2: currentTeam.color2, size: 120),
                      const SizedBox(height: 20),
                      Text(currentTeam.name,
                          style: TextStyle(
                              color: colors.primaryText,
                              fontSize: 32,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.location_on, color: colors.accent, size: 18),
                          const SizedBox(width: 5),
                          Text(currentTeam.city,
                              style: TextStyle(color: colors.secondaryText, fontSize: 18, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: colors.background.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(15)
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildStat(colors, 'Rating', currentTeam.averageRating.toStringAsFixed(2), Icons.star),
                            Container(width: 1, height: 40, color: colors.secondaryText.withOpacity(0.3)),
                            _buildStat(colors, 'Sıralama', '#${currentTeam.rank}', Icons.leaderboard),
                            Container(width: 1, height: 40, color: colors.secondaryText.withOpacity(0.3)),
                            _buildStat(colors, 'Oyuncu', '${currentTeam.members.length}', Icons.groups),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                _buildPendingPayments(colors, currentTeam),
                if (isCaptain) ...[
                  const SizedBox(height: 24),
                  _buildSectionCard(
                    colors,
                    title: 'Oyuncu Davet Et',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _inviteUsernameController,
                                decoration: InputDecoration(
                                  hintText: 'Kullanıcı adı ile ara...',
                                  hintStyle: TextStyle(color: colors.secondaryText, fontSize: 13),
                                  prefixIcon: Icon(Icons.search, color: colors.accent, size: 20),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide.none,
                                  ),
                                  filled: true,
                                  fillColor: colors.background.withOpacity(0.5),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                                ),
                                style: TextStyle(color: colors.primaryText, fontSize: 14),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              decoration: BoxDecoration(
                                color: colors.accent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: _isLoadingInvite 
                                ? const Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                                  )
                                : IconButton(
                                  icon: const Icon(Icons.send, color: Colors.white, size: 20),
                                  onPressed: _searchAndInviteUserToTeam,
                                ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                _buildSectionCard(
                  colors,
                  title: 'Takım Kadrosu',
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: _fetchMembersData(currentTeam.members),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: CircularProgressIndicator(),
                        ));
                      }
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Text('Üye bilgisi bulunamadı.', style: TextStyle(color: colors.secondaryText)),
                        );
                      }
                      final members = snapshot.data!;
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: members.length,
                        separatorBuilder: (context, index) => Divider(color: colors.accent.withOpacity(0.1), height: 1),
                        itemBuilder: (context, index) {
                          final member = members[index];
                          final isMemberCaptain = member['id'] == currentTeam.captainId;
                          return MemberListItem(
                            username: member['username'],
                            rating: member['rating'],
                            position: member['position'],
                            isCaptain: isMemberCaptain,
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionCard(
                  colors,
                  title: 'Maç Geçmişi',
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Center(
                        child: Text('Oynanmış maç bulunmamaktadır.',
                            style: TextStyle(color: colors.secondaryText))),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      }
    );
  }

  Future<List<Map<String, dynamic>>> _fetchMembersData(List<String> memberIds) async {
    if (memberIds.isEmpty) return [];
    try {
      final userDocs = await FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: memberIds)
          .get();
      return userDocs.docs
          .map((doc) {
             final data = doc.data();
              final positions = data['positions'] as List<dynamic>?;
              final positionString = positions != null && positions.isNotEmpty
                  ? positions.join(', ')
                  : 'Belirtilmemiş';
            return {
                'id': doc.id,
                'username': data['username'] ?? 'Bilinmeyen',
                'rating': (data['rating'] ?? 0.0).toDouble(),
                'position': positionString,
              };
          })
          .toList();
    } catch (e) {
      return [];
    }
  }

  Widget _buildStat(AppColors colors, String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: colors.accent, size: 28),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(color: colors.primaryText, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: colors.secondaryText, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildSectionCard(AppColors colors, {required String title, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.accent.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(title, style: TextStyle(color: colors.primaryText, fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          Divider(color: colors.accent.withOpacity(0.1), height: 1),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: child,
          ),
        ],
      ),
    );
  }
}
//-*-*-*-*-*-*-*-*-*-*-*-* WIDGETS *-*-*-*-*-*-*-*-*-*-*-*//
class CreateTeamForm extends StatefulWidget {
  final Function(Team) onTeamCreated;

  const CreateTeamForm({super.key, required this.onTeamCreated});

  @override
  _CreateTeamFormState createState() => _CreateTeamFormState();
}

class _CreateTeamFormState extends State<CreateTeamForm> {
  final _formKey = GlobalKey<FormState>();
  final _teamNameController = TextEditingController();
  String? _selectedCity;
  Color _teamColor1 = const Color(0xFF00E5A0);
  Color _teamColor2 = const Color(0xFF1E2330);
  List<String> _selectedFriends = [];
  List<Map<String, dynamic>> _friends = [];
  bool _isLoading = false;

  final _inviteUsernameController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _fetchFriends();
  }

  Future<void> _fetchFriends() async {
    setState(() {
      _isLoading = true;
    });
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final friendIds = List<String>.from(userDoc.data()?['friends'] ?? []);

      if (friendIds.isNotEmpty) {
        final friendDocs = await FirebaseFirestore.instance
            .collection('users')
            .where(FieldPath.documentId, whereIn: friendIds)
            .get();

        if (mounted) {
          setState(() {
            _friends = friendDocs.docs
                .map((doc) => {
                      'id': doc.id,
                      'username': doc.data()['username'] ?? 'Bilinmeyen',
                      'rating': (doc.data()['rating'] ?? 0.0).toDouble()
                    })
                .toList();
          });
        }
      }
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _searchAndInviteUser() async {
    final username = _inviteUsernameController.text.trim();
    if (username.isEmpty) return;

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    setState(() => _isLoading = true);

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: username)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final userDoc = querySnapshot.docs.first;
        final userId = userDoc.id;

        if (userId == currentUser.uid) {
          _showErrorSnackBar('Kendinizi davet edemezsiniz.');
        } else if (_selectedFriends.contains(userId)) {
          _showErrorSnackBar('Bu kullanıcı zaten davet listesinde.');
        } else {
          setState(() {
            _selectedFriends.add(userId);
            // Add to _friends list temporarily to display in the list if not already there
            if (!_friends.any((f) => f['id'] == userId)) {
              _friends.insert(0, {
                'id': userId,
                'username': userDoc.data()['username'] ?? 'Bilinmeyen',
                'rating': (userDoc.data()['rating'] ?? 0.0).toDouble()
              });
            }
          });
          _inviteUsernameController.clear();
          FocusScope.of(context).unfocus();
        }
      } else {
        _showErrorSnackBar('Kullanıcı bulunamadı.');
      }
    } catch (e) {
      _showErrorSnackBar('Hata oluştu: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: theme.colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _createTeam() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() => _isLoading = false);
        return;
      }

      // 1. Members only consists of the creator initially
      final List<String> memberIds = [user.uid];
      
      // Calculate initial rating (just the creator's rating)
      double initialRating = 0.0;
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        initialRating = (userDoc.data()!['rating'] ?? 0.0).toDouble();
      }

      final cityTeamQuery = await FirebaseFirestore.instance
          .collection('teams')
          .where('city', isEqualTo: _selectedCity)
          .get();
      final rank = cityTeamQuery.docs.length + 1;

      final newTeamData = {
        'name': _teamNameController.text,
        'city': _selectedCity,
        'color1': _teamColor1.value,
        'color2': _teamColor2.value,
        'members': memberIds,
        'captainId': user.uid,
        'averageRating': initialRating,
        'rank': rank,
      };

      try {
        // Create Team
        final docRef = await FirebaseFirestore.instance.collection('teams').add(newTeamData);
        
        // 2. Send Invites to Selected Friends
        final currentUsername = userDoc.data()?['username'] ?? 'Bir oyuncu';
        final batch = FirebaseFirestore.instance.batch();
        for (String friendId in _selectedFriends) {
          final inviteRef = FirebaseFirestore.instance
              .collection('users')
              .doc(friendId)
              .collection('invites')
              .doc();
          batch.set(inviteRef, {
            'type': 'team',
            'teamId': docRef.id,
            'teamName': _teamNameController.text,
            'invitedBy': currentUsername,
            'timestamp': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();

        final createdTeam = Team(
          id: docRef.id,
          name: _teamNameController.text,
          city: _selectedCity!,
          color1: _teamColor1,
          color2: _teamColor2,
          members: memberIds,
          captainId: user.uid,
          averageRating: initialRating,
          rank: rank,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Takım oluşturuldu ve davetler gönderildi!'),
              backgroundColor: Colors.green,
            ),
          );
          widget.onTeamCreated(createdTeam);
        }
      } catch (e) {
        _showErrorSnackBar('Takım oluşturulurken hata oluştu: $e');
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return _isLoading
        ? Center(child: CircularProgressIndicator(color: colors.accent))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSectionCard(
                    colors,
                    title: 'Yeni Takım Bilgileri',
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _teamNameController,
                          decoration: InputDecoration(
                            labelText: 'Takım Adı',
                            labelStyle: TextStyle(color: colors.secondaryText),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: colors.accent.withOpacity(0.5)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: colors.accent.withOpacity(0.2)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: colors.accent),
                            ),
                            filled: true,
                            fillColor: colors.background.withOpacity(0.5),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Lütfen bir takım adı girin';
                            return null;
                          },
                          style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _selectedCity,
                          hint: Text('Şehir Seçin', style: TextStyle(color: colors.secondaryText)),
                          dropdownColor: colors.cardBackground,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: colors.accent.withOpacity(0.2)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: colors.accent.withOpacity(0.2)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: colors.accent),
                            ),
                            filled: true,
                            fillColor: colors.background.withOpacity(0.5),
                          ),
                          items: ['İstanbul', 'Ankara', 'İzmir', 'Bursa', 'Antalya']
                              .map((city) =>
                                  DropdownMenuItem(value: city, child: Text(city, style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold))))
                              .toList(),
                          onChanged: (value) => setState(() => _selectedCity = value),
                          validator: (value) {
                            if (value == null) return 'Lütfen bir şehir seçin';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildSectionCard(
                    colors,
                    title: 'Takım Renkleri & Logo',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildColorPicker(context, 'Ana Renk', _teamColor1,
                            (color) => setState(() => _teamColor1 = color)),
                        TeamLogo(color1: _teamColor1, color2: _teamColor2, size: 80),
                        _buildColorPicker(context, 'İkinci Renk', _teamColor2,
                            (color) => setState(() => _teamColor2 = color)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildSectionCard(
                    colors,
                    title: 'Kadroyu Oluştur (Davet Et)',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _inviteUsernameController,
                                decoration: InputDecoration(
                                  hintText: 'Kullanıcı adı ile ara...',
                                  hintStyle: TextStyle(color: colors.secondaryText, fontSize: 13),
                                  prefixIcon: Icon(Icons.search, color: colors.accent, size: 20),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide.none,
                                  ),
                                  filled: true,
                                  fillColor: colors.background.withOpacity(0.5),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                                ),
                                style: TextStyle(color: colors.primaryText, fontSize: 14),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              decoration: BoxDecoration(
                                color: colors.accent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.person_add, color: Colors.white, size: 20),
                                onPressed: _searchAndInviteUser,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Davet Listesi: (${_selectedFriends.length} kişi seçildi)', style: TextStyle(color: colors.secondaryText, fontSize: 13, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          constraints: const BoxConstraints(maxHeight: 250),
                          decoration: BoxDecoration(
                            color: colors.background.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: colors.accent.withOpacity(0.1)),
                          ),
                          child: _friends.isEmpty && _selectedFriends.isEmpty
                              ? Center(child: Padding(
                                padding: const EdgeInsets.all(20.0),
                                child: Text('Arkadaş listeniz boş. Kullanıcı adıyla oyuncu arayabilirsiniz.', textAlign: TextAlign.center, style: TextStyle(color: colors.secondaryText, fontSize: 13)),
                              ))
                              : ListView.separated(
                                  shrinkWrap: true,
                                  itemCount: _friends.length,
                                  separatorBuilder: (context, index) => Divider(color: colors.accent.withOpacity(0.1), height: 1),
                                  itemBuilder: (context, index) {
                                    final friend = _friends[index];
                                    final isSelected = _selectedFriends.contains(friend['id']);
                                    return ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: colors.avatarBg,
                                        radius: 18,
                                        child: Text(friend['username'].toString()[0].toUpperCase(), style: TextStyle(color: colors.accent, fontWeight: FontWeight.bold, fontSize: 14)),
                                      ),
                                      title: Text(friend['username'], style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold, fontSize: 14)),
                                      subtitle: Row(
                                        children: [
                                          const Icon(Icons.star, color: Colors.amber, size: 12),
                                          const SizedBox(width: 4),
                                          Text('${friend['rating'].toStringAsFixed(2)}', style: TextStyle(color: colors.secondaryText, fontSize: 12)),
                                        ],
                                      ),
                                      trailing: isSelected
                                          ? IconButton(
                                              icon: const Icon(Icons.check_circle, color: Colors.green),
                                              onPressed: () => setState(() => _selectedFriends.remove(friend['id'])),
                                            )
                                          : IconButton(
                                              icon: Icon(Icons.circle_outlined, color: colors.secondaryText),
                                              onPressed: () => setState(() => _selectedFriends.add(friend['id'])),
                                            ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: _createTeam,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.accent,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor: colors.accent.withOpacity(0.5),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                    ),
                    child: const Text('TAKIMI OLUŞTUR VE DAVET ET'),
                  ),
                ],
              ),
            ),
          );
  }

  Widget _buildSectionCard(AppColors colors, {required String title, required Widget child}) {
    return Card(
      color: colors.cardBackground,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: colors.accent, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildColorPicker(
      BuildContext context, String title, Color color, Function(Color) onColorChanged) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Column(
      children: [
        Text(title, style: TextStyle(color: colors.secondaryText)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () async {
            final selectedColor = await showDialog<Color>(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: colors.cardBackground,
                title: Text('Renk Seç', style: TextStyle(color: colors.primaryText)),
                content: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    Colors.red, Colors.green, Colors.blue, Colors.yellow, Colors.orange, Colors.purple,
                    Colors.black, Colors.white, Colors.cyan, Colors.brown, Colors.grey,
                  ]
                      .map((c) => GestureDetector(
                            onTap: () => Navigator.of(context).pop(c),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: c,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: colors.secondaryText.withOpacity(0.5))
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ),
            );
            if (selectedColor != null) {
              onColorChanged(selectedColor);
            }
          },
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: colors.accent, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class MemberListItem extends StatelessWidget {
  final String username;
  final double rating;
  final String position;
  final bool isCaptain;

  const MemberListItem({
    super.key,
    required this.username,
    required this.rating,
    required this.position,
    this.isCaptain = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.avatarBg,
        child: Text(username[0].toUpperCase(), style: TextStyle(color: colors.accent)),
      ),
      title: Text(username, style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
      subtitle: Row(
        children: [
          Icon(Icons.star, color: Colors.amber, size: 16),
          const SizedBox(width: 4),
          Text(rating.toStringAsFixed(2), style: TextStyle(color: colors.secondaryText)),
          const SizedBox(width: 8),
          Icon(Icons.person_pin_circle_outlined, color: colors.secondaryText, size: 16),
          const SizedBox(width: 4),
          Expanded(child: Text(position, style: TextStyle(color: colors.secondaryText), overflow: TextOverflow.ellipsis)),
        ],
      ),
      trailing: isCaptain
          ? Chip(
              label: const Text('Kaptan'),
              backgroundColor: colors.accent.withOpacity(0.2),
              labelStyle: TextStyle(color: colors.accent, fontWeight: FontWeight.bold),
            )
          : null,
    );
  }
}

class TeamLogo extends StatelessWidget {
  final Color color1;
  final Color color2;
  final double size;

  const TeamLogo({super.key, required this.color1, required this.color2, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _ShieldPainter(color1, color2),
    );
  }
}

class _ShieldPainter extends CustomPainter {
  final Color color1;
  final Color color2;

  _ShieldPainter(this.color1, this.color2);

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint();
    final Path path = Path();

    // Shield shape
    path.moveTo(size.width / 2, 0);
    path.lineTo(size.width, size.height * 0.2);
    path.lineTo(size.width, size.height * 0.8);
    path.quadraticBezierTo(size.width, size.height, size.width / 2, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height * 0.8);
    path.lineTo(0, size.height * 0.2);
    path.close();

    // Split colors
    final Rect shieldRect = path.getBounds();
    paint.shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [color1, color2],
    ).createShader(shieldRect);

    canvas.drawPath(path, paint);

    // Border
    paint.shader = null;
    paint.color = color1.withOpacity(0.5);
    paint.strokeWidth = 3;
    paint.style = PaintingStyle.stroke;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
