import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'mesaj.dart';
import 'show.dart';
import 'lobby.dart';
import 'theme/app_theme.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  void _addFriend() async {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final username = _searchController.text.trim();
    if (username.isEmpty) return;

    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final usersRef = _firestore.collection('users');
    final querySnapshot =
        await usersRef.where('username', isEqualTo: username).get();

    if (querySnapshot.docs.isNotEmpty) {
      final friendDoc = querySnapshot.docs.first;
      final friendId = friendDoc.id;

      if (friendId == currentUser.uid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Kendinizi arkadaş olarak ekleyemezsiniz.'),
            backgroundColor: theme.colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final currentUserFriendsRef =
          usersRef.doc(currentUser.uid).collection('friends').doc(friendId);
      final friendFriendsRef =
          usersRef.doc(friendId).collection('friends').doc(currentUser.uid);

      await currentUserFriendsRef.set({'status': 'pending'});
      await friendFriendsRef.set({'status': 'requested'});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$username adlı kullanıcıya arkadaşlık isteği gönderildi.'),
          backgroundColor: colors.accent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _searchController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Kullanıcı bulunamadı.'),
          backgroundColor: theme.colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // --- DÜZELTİLDİ: Arkadaşlık isteği kabul etme fonksiyonu ---
  void _acceptFriendRequest(String friendId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final usersRef = _firestore.collection('users');

    // İstek gönderen ve alan kullanıcının arkadaşlık durumunu 'accepted' yap
    final currentUserFriendDoc = usersRef.doc(currentUser.uid).collection('friends').doc(friendId);
    final friendUserFriendDoc = usersRef.doc(friendId).collection('friends').doc(currentUser.uid);

    try {
      await _firestore.runTransaction((transaction) async {
        transaction.update(currentUserFriendDoc, {'status': 'accepted'});
        transaction.update(friendUserFriendDoc, {'status': 'accepted'});
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Arkadaşlık isteği kabul edildi.'),
            backgroundColor: Colors.green),
      );
    } catch (e) {
       ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('İstek kabul edilirken bir hata oluştu: $e')),
      );
    }
  }

  // --- DÜZELTİLDİ: Arkadaşlık isteği reddetme fonksiyonu ---
  void _declineFriendRequest(String friendId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final usersRef = _firestore.collection('users');

    // Her iki taraftan da arkadaşlık kaydını sil
    final currentUserFriendDoc = usersRef.doc(currentUser.uid).collection('friends').doc(friendId);
    final friendUserFriendDoc = usersRef.doc(friendId).collection('friends').doc(currentUser.uid);

     try {
      await _firestore.runTransaction((transaction) async {
        transaction.delete(currentUserFriendDoc);
        transaction.delete(friendUserFriendDoc);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Arkadaşlık isteği reddedildi.')),
      );
    } catch (e) {
       ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('İstek reddedilirken bir hata oluştu: $e')),
      );
    }
  }

  Future<void> _acceptTeamInvite(DocumentSnapshot invite, String teamId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;
    
    try {
      // 1. Add user to team members
      await _firestore.collection('teams').doc(teamId).update({
        'members': FieldValue.arrayUnion([currentUser.uid])
      });

      // 2. Recalculate average rating
      final teamDoc = await _firestore.collection('teams').doc(teamId).get();
      if (teamDoc.exists) {
        final members = List<String>.from(teamDoc.data()?['members'] ?? []);
        double totalRating = 0.0;
        int ratingCount = 0;

        if (members.isNotEmpty) {
          for (var i = 0; i < members.length; i += 10) {
            final chunk = members.sublist(i, members.length > i + 10 ? i + 10 : members.length);
            final userDocs = await _firestore.collection('users').where(FieldPath.documentId, whereIn: chunk).get();
            for (var doc in userDocs.docs) {
               totalRating += (doc.data()['rating'] ?? 0.0).toDouble();
               ratingCount++;
            }
          }
        }

        final averageRating = ratingCount > 0 ? totalRating / ratingCount : 0.0;
        await _firestore.collection('teams').doc(teamId).update({
          'averageRating': averageRating
        });
      }

      // 3. Delete invite
      await invite.reference.delete();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Takıma katıldınız!'),
            backgroundColor: Theme.of(context).extension<AppColors>()!.accent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata oluştu: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    final currentUser = _auth.currentUser;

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
          child: Column(
            children: [
              Container(
                height: 200,
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/images/mahalle.jpg'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colors.accent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.people, color: colors.accent, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Arkadaşlar',
                          style: TextStyle(
                            color: colors.primaryText,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: colors.cardBackground.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.accent.withOpacity(0.3), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: theme.brightness == Brightness.dark
                                ? Colors.black.withOpacity(0.3)
                                : Colors.black.withOpacity(0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search, color: colors.accent.withOpacity(0.7), size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                hintText: 'Kullanıcı adıyla ara...',
                                hintStyle: TextStyle(color: colors.secondaryText, fontSize: 14),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              style: TextStyle(color: colors.primaryText, fontSize: 15),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: colors.accent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: IconButton(
                              icon: Icon(Icons.person_add_alt_1, color: colors.accent, size: 20),
                              onPressed: _addFriend,
                              tooltip: 'Arkadaş Ekle',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('users')
                    .doc(currentUser?.uid)
                    .collection('invites')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  final invites = snapshot.data!.docs;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Text(
                          'Davetler',
                          style: TextStyle(
                            color: colors.accent,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: invites.length,
                        itemBuilder: (context, index) {
                          final invite = invites[index];
                          final inviteData = invite.data() as Map<String, dynamic>;
                          final type = inviteData['type'] ?? 'lobby';
                          final inviterName = inviteData['invitedBy'] ?? 'Bir arkadaş';

                          if (type == 'team') {
                            final teamName = inviteData['teamName'] ?? 'Bir takım';
                            final teamId = inviteData['teamId'];
                            
                            return Card(
                              color: colors.cardBackground,
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              child: ListTile(
                                leading: Icon(Icons.shield, color: colors.accent),
                                title: Text('$inviterName seni $teamName takımına davet ediyor.', style: TextStyle(color: colors.primaryText, fontSize: 14)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.check, color: Colors.green),
                                      onPressed: () => _acceptTeamInvite(invite, teamId),
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.close, color: theme.colorScheme.error),
                                      onPressed: () => invite.reference.delete(),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          } else {
                            final lobbyName = inviteData['lobbyName'] ?? 'Bir lobi';
                            final lobbyId = inviteData['lobbyId'];

                            return Card(
                              color: colors.cardBackground,
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              child: ListTile(
                                leading: Icon(Icons.sports_soccer, color: colors.accent),
                                title: Text('$inviterName seni $lobbyName lobisine davet ediyor.', style: TextStyle(color: colors.primaryText, fontSize: 14)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.check, color: Colors.green),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (context) => LobbyScreen(lobbyId: lobbyId)),
                                        );
                                        invite.reference.delete();
                                      },
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.close, color: theme.colorScheme.error),
                                      onPressed: () => invite.reference.delete(),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  );
                },
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('users')
                      .doc(currentUser?.uid)
                      .collection('friends')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Bir hata oluştu.',
                          style: TextStyle(color: colors.primaryText.withOpacity(0.7)),
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(color: colors.accent),
                      );
                    }

                    final friends = snapshot.data!.docs;

                    if (friends.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: colors.cardBackground.withOpacity(0.5),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.people_outline, color: colors.primaryText.withOpacity(0.3), size: 64),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Henüz arkadaşınız yok',
                              style: TextStyle(
                                color: colors.primaryText.withOpacity(0.8),
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 40),
                              child: Text(
                                'Yukarıdaki arama kutusundan kullanıcı adı ile arkadaş ekleyebilirsiniz',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colors.secondaryText,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final friendRequests = friends.where((doc) => doc['status'] == 'requested').toList();
                    final acceptedFriends = friends.where((doc) => doc['status'] == 'accepted').toList();

                    return ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      children: [
                        if (friendRequests.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [colors.accent.withOpacity(0.15), colors.accent.withOpacity(0.05)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: colors.accent.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.notifications_active, color: colors.accent, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'Arkadaşlık İstekleri',
                                  style: TextStyle(
                                    color: colors.accent,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: colors.accent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${friendRequests.length}',
                                    style: TextStyle(
                                      color: colors.background,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        ...friendRequests.map((friend) {
                          final friendId = friend.id;
                          return _buildFriendCard(friendId, true, colors, theme);
                        }),
                        if (acceptedFriends.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: colors.cardBackground.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: colors.primaryText.withOpacity(0.1)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.people, color: colors.primaryText.withOpacity(0.7), size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'Tüm Arkadaşlar',
                                  style: TextStyle(
                                    color: colors.primaryText,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${acceptedFriends.length}',
                                  style: TextStyle(
                                    color: colors.secondaryText,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        ...acceptedFriends.map((friend) {
                          final friendId = friend.id;
                          return _buildFriendCard(friendId, false, colors, theme);
                        }),
                        const SizedBox(height: 20),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFriendCard(String friendId, bool isRequest, AppColors colors, ThemeData theme) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('users').doc(friendId).snapshots(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData) {
          return const SizedBox.shrink();
        }

        final userData = userSnapshot.data!.data() as Map<String, dynamic>;
        final lastSeen = userData['lastSeen'] as Timestamp?;
        final isOnline = lastSeen != null &&
            DateTime.now().difference(lastSeen.toDate()).inMinutes < 5;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: colors.cardBackground.withOpacity(0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.primaryText.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(
                color: theme.brightness == Brightness.dark
                    ? Colors.black.withOpacity(0.3)
                    : Colors.black.withOpacity(0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ShowProfileScreen(userId: friendId),
                ),
              );
            },
            leading: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [colors.accent.withOpacity(0.3), colors.avatarBg],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: CircleAvatar(
                    radius: 26,
                    backgroundColor: colors.avatarBg,
                    child: Text(
                      (userData['username'] ?? '?')[0].toUpperCase(),
                      style: TextStyle(
                        color: colors.accent,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ),
                if (isOnline && !isRequest)
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.cardBackground, width: 2.5),
                      ),
                    ),
                  ),
              ],
            ),
            title: Text(
              userData['username'] ?? '',
              style: TextStyle(
                color: colors.primaryText,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: !isRequest
                ? Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                isOnline
                    ? 'Çevrimiçi'
                    : (lastSeen != null
                    ? 'Son görülme: ${_formatDate(lastSeen.toDate())}'
                    : 'Çevrimdışı'),
                style: TextStyle(
                  color: isOnline ? colors.accent : colors.secondaryText,
                  fontSize: 12,
                ),
              ),
            )
                : null,
            trailing: isRequest
                ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: colors.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconButton(
                    icon: Icon(Icons.check, color: colors.accent, size: 20),
                    onPressed: () => _acceptFriendRequest(friendId),
                    tooltip: 'Kabul Et',
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconButton(
                    icon: Icon(Icons.close, color: theme.colorScheme.error, size: 20),
                    onPressed: () => _declineFriendRequest(friendId),
                    tooltip: 'Reddet',
                  ),
                ),
              ],
            )
                : Container(
              decoration: BoxDecoration(
                color: colors.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: IconButton(
                icon: Icon(Icons.chat_bubble, color: colors.accent, size: 20),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MessageScreen(
                        friendId: friendId,
                        friendName: userData['username'] ?? '',
                      ),
                    ),
                  );
                },
                tooltip: 'Mesaj Gönder',
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}dk önce';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}sa önce';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}g önce';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
