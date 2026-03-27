import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'venue_detail_screen.dart';
import 'theme/app_theme.dart';
import 'show.dart';
import 'profile_screen.dart';

class LobbyScreen extends StatefulWidget {
  final String lobbyId;

  const LobbyScreen({Key? key, required this.lobbyId}) : super(key: key);

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen>
    with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late DocumentReference _lobbyRef;

  late AnimationController _neonController;
  late AnimationController _drawController;
  final TextEditingController _chatController = TextEditingController();

  bool _fieldOpen = true;
  Set<String> _friends = {};
  String _username = 'Anonim';
  bool _autoJoinAttempted = false;

  @override
  void initState() {
    super.initState();
    _lobbyRef = _firestore.collection('lobbies').doc(widget.lobbyId);

    _neonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _drawController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
      lowerBound: 0.0,
      upperBound: 1.0,
    )..forward();

    _loadFriends();
    _loadUsername();
  }

  Future<void> _autoJoinTeamIfNecessary() async {
    final user = _auth.currentUser;
    if (user == null || _autoJoinAttempted) return;
    
    _autoJoinAttempted = true; 

    final lobbySnapshot = await _lobbyRef.get();
    if (!lobbySnapshot.exists) return;

    final lobbyData = lobbySnapshot.data() as Map<String, dynamic>;
    final List<dynamic> teamA = lobbyData['teamA'] ?? [];
    final List<dynamic> teamB = lobbyData['teamB'] ?? [];
    final allPlayers = [...teamA, ...teamB];

    bool isPlayerInLobby = allPlayers.any((p) => p['uid'] == user.uid);

    if (!isPlayerInLobby) {
      if (teamA.length <= teamB.length) {
        await _joinTeam('A');
      } else {
        await _joinTeam('B');
      }
    }
  }

  Future<void> _loadUsername() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final userData = await _firestore.collection('users').doc(user.uid).get();
    if (userData.exists) {
      setState(() {
        _username = userData.data()?['username'] ?? user.displayName ?? 'Anonim';
      });
    } else if (user.displayName != null && user.displayName!.isNotEmpty) {
      setState(() {
         _username = user.displayName!;
      });
    }
  }

  Future<void> _loadFriends() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final friendsSnapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('friends')
        .where('status', isEqualTo: 'accepted')
        .get();

    final friendUids = friendsSnapshot.docs.map((doc) => doc.id).toList();

    setState(() {
      _friends = friendUids.toSet();
    });
  }

  Future<void> _shareLobbyLink() async {
    final lobbySnapshot = await _lobbyRef.get();
    final lobbyData = lobbySnapshot.data() as Map<String, dynamic>?;
    if (lobbyData == null) return;

    final bool isPublic = lobbyData['isPublic'] ?? false;

    if (isPublic) {
      final String name = lobbyData['name'] ?? "bir lobiye";
      final String link = "https://sahadayiz-3bdfb.web.app/?lobbyId=${widget.lobbyId}";
      await Share.share('Seni $name davet ediyor! Katılmak için tıkla: $link');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Özel lobiler paylaşılamaz.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _showChatBottomSheet(AppColors colors) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        
        void sendMessage() {
            if (_chatController.text.trim().isEmpty) return;
            final user = _auth.currentUser;
            if (user == null) return;

            _lobbyRef.collection('chat_messages').add({
              'senderId': user.uid,
              'senderName': _username,
              'message': _chatController.text.trim(),
              'timestamp': FieldValue.serverTimestamp(),
            });

            _chatController.clear();
        }

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
                height: MediaQuery.of(context).size.height * 0.6,
                decoration: BoxDecoration(
                  color: colors.cardBackground,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: colors.secondaryText.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text("Sohbet", style: TextStyle(color: colors.primaryText, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: _lobbyRef.collection('chat_messages').orderBy('timestamp', descending: true).snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return Center(child: CircularProgressIndicator(color: colors.accent));
                          }
                          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                            return Center(
                              child: Text(
                                "Henüz mesaj yok. İlk mesajı sen gönder!",
                                style: TextStyle(color: colors.secondaryText),
                              ),
                            );
                          }

                          final messages = snapshot.data!.docs;

                          return ListView.builder(
                            reverse: true,
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final msg = messages[index].data() as Map<String, dynamic>;
                              final isMe = _auth.currentUser != null && msg['senderId'] == _auth.currentUser!.uid;
                              final senderName = msg['senderName'] ?? 'Anonim';
                              
                              return Align(
                                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: isMe ? colors.accent.withOpacity(0.9) : colors.avatarBg,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isMe ? "Siz" : senderName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isMe ? colors.avatarBg : colors.primaryText,
                                          fontSize: 12
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        msg['message'] ?? '',
                                        style: TextStyle(color: isMe ? colors.avatarBg : colors.primaryText),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _chatController,
                            style: TextStyle(color: colors.primaryText),
                            decoration: InputDecoration(
                              hintText: 'Mesaj yaz...',
                              hintStyle: TextStyle(color: colors.secondaryText),
                              filled: true,
                              fillColor: colors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                            onSubmitted: (_) => sendMessage(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                           color: colors.accent,
                           borderRadius: BorderRadius.circular(25),
                           child: InkWell(
                             borderRadius: BorderRadius.circular(25),
                             onTap: sendMessage,
                             child: const SizedBox(
                               width: 50,
                               height: 50,
                               child: Icon(Icons.send, color: Colors.white),
                             ),
                           ),
                        )
                      ],
                    ),
                  ],
                ),
              ),
        );
      },
    );
  }

  Future<void> _joinTeam(String team, {String? userId, String? username}) async {
    final playerUid = userId ?? _auth.currentUser?.uid;
    if (playerUid == null) return;
    
    final playerName = username ?? _username;

    final userDataSnapshot = await _firestore.collection('users').doc(playerUid).get();
    Map<String, dynamic> playerData;

    if (userDataSnapshot.exists) {
      final userData = userDataSnapshot.data()!;
      final positions = userData['positions'] as List<dynamic>?;
      final defaultPosition = positions?.isNotEmpty == true ? positions!.first : 'ST';

      playerData = {
        'uid': playerUid,
        'username': userData['username'] ?? playerName,
        'skillLevel': userData['skillLevel'] ?? 'Belirsiz',
        'position': defaultPosition,
        'ready': false,
      };
    } else {
      playerData = {
        'uid': playerUid,
        'username': playerName,
        'skillLevel': 'Belirsiz',
        'position': 'ST',
        'ready': false,
      };
    }

    await _firestore.runTransaction((transaction) async {
      final lobbySnapshot = await transaction.get(_lobbyRef);
      if (!lobbySnapshot.exists) return;

      Map<String, dynamic> data = lobbySnapshot.data() as Map<String, dynamic>;
      List<dynamic> teamA = List.from(data['teamA'] ?? []);
      List<dynamic> teamB = List.from(data['teamB'] ?? []);
      List<dynamic> players = List.from(data['players'] ?? []);

      teamA.removeWhere((player) => player['uid'] == playerUid);
      teamB.removeWhere((player) => player['uid'] == playerUid);
      players.removeWhere((pUid) => pUid == playerUid);

      if (team == 'A') {
        teamA.add(playerData);
      } else if (team == 'B') {
        teamB.add(playerData);
      }
      players.add(playerUid);

      transaction.update(_lobbyRef, {'teamA': teamA, 'teamB': teamB, 'players': players});
    });
  }

  Future<void> _changePosition(String newPosition) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.runTransaction((transaction) async {
      final lobbySnapshot = await transaction.get(_lobbyRef);
      if (!lobbySnapshot.exists) return;

      Map<String, dynamic> data = lobbySnapshot.data() as Map<String, dynamic>;
      List<dynamic> teamA = List.from(data['teamA'] ?? []);
      List<dynamic> teamB = List.from(data['teamB'] ?? []);

      for (var player in teamA) {
        if (player['uid'] == user.uid) {
          player['position'] = newPosition;
          break;
        }
      }
      for (var player in teamB) {
        if (player['uid'] == user.uid) {
          player['position'] = newPosition;
          break;
        }
      }
      transaction.update(_lobbyRef, {'teamA': teamA, 'teamB': teamB});
    });
    Navigator.pop(context);
  }

  Future<void> _updateTeamName(String team, String newName) async {
    if (newName.trim().isEmpty) return;
    await _lobbyRef.update({
      team == 'A' ? 'teamAName' : 'teamBName': newName.trim(),
    });
  }

  Future<void> _updateMatchType(String? newType) async {
    if (newType == null) return;
    await _lobbyRef.update({'matchType': newType});
  }

  Future<void> _toggleReady() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.runTransaction((transaction) async {
      final lobbySnapshot = await transaction.get(_lobbyRef);
      if (!lobbySnapshot.exists) return;

      Map<String, dynamic> data = lobbySnapshot.data() as Map<String, dynamic>;
      List<dynamic> teamA = List.from(data['teamA'] ?? []);
      List<dynamic> teamB = List.from(data['teamB'] ?? []);

      for (var player in teamA) {
        if (player['uid'] == user.uid) {
          player['ready'] = !(player['ready'] == true);
          break;
        }
      }
      for (var player in teamB) {
        if (player['uid'] == user.uid) {
          player['ready'] = !(player['ready'] == true);
          break;
        }
      }
      transaction.update(_lobbyRef, {'teamA': teamA, 'teamB': teamB});
    });
  }

  Future<void> _sendInvite(String friendId, String friendName) async {
    final lobbyData = await _lobbyRef.get();
    final lobbyName = (lobbyData.data() as Map<String, dynamic>?)?['name'] ?? 'bir lobi';
    final inviterName = _auth.currentUser?.displayName ?? 'Bir arkadaşın';

    await _firestore.collection('users').doc(friendId).collection('invites').doc(widget.lobbyId).set({
      'lobbyId': widget.lobbyId,
      'lobbyName': lobbyName,
      'invitedBy': inviterName,
      'timestamp': FieldValue.serverTimestamp(),
    });

    Navigator.pop(context);

    if (!mounted) return;
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$friendName lobiye davet edildi.', style: TextStyle(color: colors.avatarBg)),
        backgroundColor: colors.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showInviteFriendsDialog(ThemeData theme, AppColors colors, List<dynamic> playersInLobby) async {
    final playerUidsInLobby = playersInLobby.map((p) => p['uid']).toSet();
    final friendsToInvite = _friends.where((uid) => !playerUidsInLobby.contains(uid)).toList();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: colors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.accent.withOpacity(0.3)),
          ),
          title: Row(
            children: [
              Icon(Icons.group_add, color: colors.accent),
              const SizedBox(width: 10),
              Text('Arkadaşlarını Davet Et', style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: friendsToInvite.isEmpty
                ? Center(
              child: Text('Davet edilecek arkadaş bulunamadı.', style: TextStyle(color: colors.secondaryText)),
            )
                : ListView.builder(
              shrinkWrap: true,
              itemCount: friendsToInvite.length,
              itemBuilder: (context, index) {
                final friendId = friendsToInvite[index];
                return FutureBuilder<DocumentSnapshot>(
                  future: _firestore.collection('users').doc(friendId).get(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return ListTile(
                        title: Text('Yükleniyor...', style: TextStyle(color: colors.secondaryText)),
                      );
                    }
                    final friendData = snapshot.data!.data() as Map<String, dynamic>;
                    final friendName = friendData['username'] ?? 'Bilinmeyen';
                    return ListTile(
                      leading: Icon(Icons.person, color: colors.accent),
                      title: Text(friendName, style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
                      trailing: GestureDetector(
                        onTap: () => _sendInvite(friendId, friendName),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: LinearGradient(
                              colors: [colors.accent, colors.accent.withOpacity(0.7)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: colors.accent.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            'Davet Et',
                            style: TextStyle(
                              color: colors.avatarBg,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Kapat', style: TextStyle(color: colors.accent)),
            )
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _neonController.dispose();
    _drawController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  Future<void> _showPaymentDialog(double pricePerPerson, List<dynamic> allPlayers,
      String venueId, AppColors colors) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final lobbySnapshot = await _lobbyRef.get();
    final lobbyData = lobbySnapshot.data() as Map<String, dynamic>?;
    final paidPlayers = List<String>.from(lobbyData?['paidPlayers'] ?? []);
    
    final bool amIPaid = paidPlayers.contains(user.uid);

    final unpaidPlayers = allPlayers
        .where((p) => !paidPlayers.contains(p['uid']))
        .toList();
    
    if (unpaidPlayers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tüm oyuncular zaten ödeme yapmış.'), backgroundColor: colors.accent),
      );
      return;
    }
    
    Set<String> selectedPlayerUids = {};
    if (!amIPaid && unpaidPlayers.any((p) => p['uid'] == user.uid)) {
      selectedPlayerUids.add(user.uid);
    }

    final Map<String, String> playerNames = {
      for (var player in allPlayers) player['uid']: player['username']
    };

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final int numberOfSelectedPlayers = selectedPlayerUids.length;
            final double totalPrice = pricePerPerson * numberOfSelectedPlayers;

            return AlertDialog(
              backgroundColor: colors.cardBackground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: colors.accent.withOpacity(0.3)),
              ),
              title: Row(
                children: [
                  Icon(Icons.payment, color: colors.accent),
                  const SizedBox(width: 10),
                  Text('Ödeme Yap',
                      style: TextStyle(
                          color: colors.primaryText,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    Text('Kişi başı ücret: ${pricePerPerson.toStringAsFixed(2)} ₺', style: TextStyle(color: colors.secondaryText)),
                    const SizedBox(height: 8),
                    Text('Seçili kişi sayısı: $numberOfSelectedPlayers', style: TextStyle(color: colors.secondaryText)),
                    const SizedBox(height: 8),
                    Text('Toplam tutar: ${totalPrice.toStringAsFixed(2)} ₺', style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold, fontSize: 16)),
                    Divider(color: colors.accent.withOpacity(0.5), height: 20),
                    
                    if (unpaidPlayers.isEmpty)
                      Center(child: Text("Ödeme yapacak kimse yok.", style: TextStyle(color: colors.secondaryText))),

                    ...unpaidPlayers.map((player) {
                      final playerUid = player['uid'];
                      final isMe = playerUid == user.uid;
                      
                      final bool canChange = !isMe || amIPaid;

                      return CheckboxListTile(
                        title: Text(player['username'] + (isMe ? " (Siz)" : ""), style: TextStyle(color: colors.primaryText)),
                        value: selectedPlayerUids.contains(playerUid),
                        activeColor: colors.accent,
                        onChanged: canChange ? (bool? value) {
                                setDialogState(() {
                                  if (value == true) {
                                    selectedPlayerUids.add(playerUid);
                                  } else {
                                    selectedPlayerUids.remove(playerUid);
                                  }
                                });
                              } : null,
                      );
                    }).toList(),
                  ],
                ),
              ),
              actions: <Widget>[
                 TextButton(
                  child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: colors.accent, foregroundColor: colors.avatarBg,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                  ),
                  child: Text('${totalPrice.toStringAsFixed(2)} ₺ Ödemeyi Onayla'),
                  onPressed: totalPrice <= 0 ? null : () async {
                    try {
                      await _firestore.runTransaction((transaction) async {
                        final userRef = _firestore.collection('users').doc(user.uid);
                        final venueRef = _firestore.collection('venues').doc(venueId);

                        final userDoc = await transaction.get(userRef);
                        final venueDoc = await transaction.get(venueRef);

                        if (!userDoc.exists) throw Exception("Kullanıcı bulunamadı!");
                        if (!venueDoc.exists) throw Exception("Mekan bulunamadı!");

                        final userData = userDoc.data() as Map<String, dynamic>;
                        final venueDataFromTransaction = venueDoc.data() as Map<String, dynamic>;

                        final currentBalance = (userData['balance'] ?? 0).toDouble();

                        if (currentBalance < totalPrice) {
                          throw Exception("Yetersiz bakiye!");
                        }

                        final newBalance = currentBalance - totalPrice;
                        final currentRevenue = (venueDataFromTransaction['totalRevenue'] ?? 0).toDouble();
                        final newRevenue = currentRevenue + totalPrice;

                        transaction.update(userRef, {'balance': newBalance});
                        transaction.update(venueRef, {'totalRevenue': newRevenue});
                        transaction.update(_lobbyRef, {
                          'paidPlayers': FieldValue.arrayUnion(selectedPlayerUids.toList())
                        });

                        for (String paidPlayerUid in selectedPlayerUids) {
                            final revenueHistoryRef = venueRef.collection('revenue_history').doc();
                            transaction.set(revenueHistoryRef, {
                                'amount': pricePerPerson,
                                'timestamp': FieldValue.serverTimestamp(),
                                'userId': paidPlayerUid,
                                'payerId': user.uid, 
                                'username': playerNames[paidPlayerUid] ?? 'Anonim',
                                'payerUsername': playerNames[user.uid] ?? 'Anonim',
                                'lobbyId': widget.lobbyId,
                            });
                        }
                      });

                      Navigator.of(context).pop(); // Close dialog

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Ödeme başarıyla alındı!'),
                          backgroundColor: colors.accent,
                        ),
                      );
                    } catch (e) {
                      Navigator.of(context).pop(); // Close dialog
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Ödeme sırasında bir hata oluştu: ${e.toString().replaceAll("Exception: ", "")}'),
                          backgroundColor: Theme.of(context).colorScheme.error,
                        ),
                      );
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _toggleFieldOpen() {
    setState(() {
      _fieldOpen = !_fieldOpen;
      if (_fieldOpen) {
        _drawController.forward(from: 0.0);
      } else {
        _drawController.reverse(from: 1.0);
      }
    });
  }

  Widget _buildCountdownWidget(AppColors colors, Map<String, dynamic> lobbyData, DateTime? matchDate, String startTime) {
    final paidPlayers = List<String>.from(lobbyData['paidPlayers'] ?? []);
    if (paidPlayers.length >= 2 || matchDate == null || startTime.isEmpty) {
      return const SizedBox.shrink();
    }

    try {
      final startTimeParts = startTime.split(':');
      int startHour = int.parse(startTimeParts[0]);
      final isPM = startTime.contains('PM');
      final isAM = startTime.contains('AM');

      if (isPM && startHour < 12) startHour += 12;
      if (isAM && startHour == 12) startHour = 0;

      final matchStartDateTime = DateTime(matchDate.year, matchDate.month, matchDate.day, startHour);
      final twentyFourHoursBefore = matchStartDateTime.subtract(const Duration(hours: 24));
      final now = DateTime.now();

      if (now.isBefore(twentyFourHoursBefore)) {
        return CountdownTimerWidget(deadline: twentyFourHoursBefore, colors: colors);
      } else {
        return const SizedBox.shrink();
      }
    } catch (e) {
      return const SizedBox.shrink();
    }
  }

  Future<void> _showEditLobbyNameDialog(BuildContext context, String currentName) async {
    final colors = Theme.of(context).extension<AppColors>()!;
    final controller = TextEditingController(text: currentName);
    
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.cardBackground,
        title: Text('Lobi Adını Düzenle', style: TextStyle(color: colors.primaryText)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: colors.primaryText),
          decoration: InputDecoration(
            hintText: 'Yeni lobi adı',
            hintStyle: TextStyle(color: colors.secondaryText),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: colors.accent.withOpacity(0.5))),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: colors.accent)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text('Kaydet', style: TextStyle(color: colors.accent)),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != currentName) {
      await _lobbyRef.update({'name': newName});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lobi adı güncellendi'), backgroundColor: Colors.green),
        );
      }
    }
  }

  Future<void> _showNeededPositionsDialog(BuildContext context, List<String> currentPositions) async {
    final colors = Theme.of(context).extension<AppColors>()!;
    final List<String> availablePositions = ['Forvet', 'Orta Saha', 'Defans', 'Kaleci'];
    List<String> selectedPositions = List.from(currentPositions);

    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: colors.cardBackground,
              title: Text('Aranan Mevkileri Seçin', style: TextStyle(color: colors.primaryText)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: availablePositions.map((pos) {
                    final isSelected = selectedPositions.contains(pos);
                    return CheckboxListTile(
                      title: Text(pos, style: TextStyle(color: colors.primaryText)),
                      value: isSelected,
                      activeColor: colors.accent,
                      checkColor: colors.avatarBg,
                      side: BorderSide(color: colors.secondaryText),
                      onChanged: (bool? value) {
                        setState(() {
                          if (value == true) {
                            selectedPositions.add(pos);
                          } else {
                            selectedPositions.remove(pos);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, selectedPositions),
                  child: Text('Kaydet', style: TextStyle(color: colors.accent)),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      await _lobbyRef.update({'neededPositions': result});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Aranan mevkiler güncellendi'), backgroundColor: Colors.green),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final user = _auth.currentUser;

    return StreamBuilder<DocumentSnapshot>(
      stream: _lobbyRef.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting || !snapshot.hasData) {
          return Scaffold(
            backgroundColor: colors.background,
            appBar: AppBar(backgroundColor: colors.avatarBg),
            body: Center(child: CircularProgressIndicator(color: colors.accent)),
          );
        }

        final lobbyData = snapshot.data!.data() as Map<String, dynamic>?;
        if (lobbyData == null) {
          return Scaffold(
            backgroundColor: colors.background,
            appBar: AppBar(title: const Text('Hata')),
            body: Center(child: Text('Lobi bulunamadı.', style: TextStyle(color: colors.primaryText))),
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
            _autoJoinTeamIfNecessary();
        });

        final bool isCreator = user != null && user.uid == lobbyData['createdBy'];
        final String matchId = lobbyData['matchId'] ?? '';
        final List<String> paidPlayers = List<String>.from(lobbyData['paidPlayers'] ?? []);
        final bool hasPaid = user != null && paidPlayers.contains(user.uid);

        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('matches').doc(matchId).get(),
          builder: (context, matchSnapshot) {
            if (matchSnapshot.connectionState == ConnectionState.waiting) {
              return Scaffold(
                backgroundColor: colors.background,
                appBar: AppBar(backgroundColor: colors.avatarBg),
                body: Center(child: CircularProgressIndicator(color: colors.accent)),
              );
            }

            final matchData = matchSnapshot.data?.data() as Map<String, dynamic>?;
            final endTime = matchData?['endTime'] ?? '';
            final startTime = matchData?['startTime'] ?? '';
            final matchDate = (matchData?['date'] as Timestamp?)?.toDate();

            if (matchDate != null && endTime.isNotEmpty && startTime.isNotEmpty) {
              try {
                final startTimePartsForAutoClose = startTime.split(':');
                int startHourForAutoClose = int.parse(startTimePartsForAutoClose[0]);
                final isPM = startTime.contains('PM');
                final isAM = startTime.contains('AM');

                if (isPM && startHourForAutoClose < 12) startHourForAutoClose += 12;
                if (isAM && startHourForAutoClose == 12) startHourForAutoClose = 0;

                final matchStartDateTime = DateTime(matchDate.year, matchDate.month, matchDate.day, startHourForAutoClose);
                final twentyFourHoursBefore = matchStartDateTime.subtract(const Duration(hours: 24));

                if (DateTime.now().isAfter(twentyFourHoursBefore) &&
                    DateTime.now().isBefore(matchStartDateTime) &&
                    paidPlayers.length < 2 &&
                    isCreator) {
                  
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => AlertDialog(
                          backgroundColor: colors.cardBackground,
                          title: Text('Lobi Kapatıldı', style: TextStyle(color: colors.primaryText)),
                          content: Text('Maçın başlamasına 24 saatten az bir süre kala yeterli ödeme (en az 2 kişi) alınmadığı için lobi otomatik olarak kapatılmıştır.', style: TextStyle(color: colors.secondaryText)),
                          actions: [
                            TextButton(
                              onPressed: () async {
                                if (mounted) {
                                  Navigator.of(context).pop();
                                }
                                await _lobbyRef.delete();
                                if (mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                              child: Text('Tamam', style: TextStyle(color: colors.accent)),
                            ),
                          ],
                        ),
                      );
                    }
                  });
                }
                
                final startTimeParts = startTime.split(':');
                int startHour = int.parse(startTimeParts[0]);
                if (startTime.contains('PM') && startHour < 12) startHour += 12;
                if (startTime.contains('AM') && startHour == 12) startHour = 0;
                
                final endTimeParts = endTime.split(':');
                int endHour = int.parse(endTimeParts[0]);
                int endMinute = int.parse(endTimeParts[1].replaceAll(RegExp(r'[^0-9]'), ''));
                if (endTime.contains('PM') && endHour < 12) endHour += 12;
                if (endTime.contains('AM') && endHour == 12) endHour = 0;
                
                var matchEndTime = DateTime(matchDate.year, matchDate.month, matchDate.day, endHour, endMinute);
                
                if (endHour < startHour) {
                  matchEndTime = matchEndTime.add(const Duration(days: 1));
                }

                if (matchEndTime.isBefore(DateTime.now())) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text('Maç Bitti'),
                        content: Text('Bu maçın süresi doldu.'),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                              Navigator.of(context).pop();
                            },
                            child: Text('Tamam'),
                          ),
                        ],
                      ),
                    );
                  });
                }
              } catch (e) {
                // Could not parse time
              }
            }
            
            final List<dynamic> teamA = lobbyData['teamA'] ?? [];
            final List<dynamic> teamB = lobbyData['teamB'] ?? [];
            final allPlayers = [...teamA, ...teamB];
            final String matchType = lobbyData['matchType'] ?? '6v6';
            final String teamAName = lobbyData['teamAName'] ?? 'A Takımı';
            final String teamBName = lobbyData['teamBName'] ?? 'B Takımı';
            final String venueId = lobbyData['venueId'] ?? '';
            final int playerCount = allPlayers.length;

            final bool isPlayerInTeam = (user != null) && (allPlayers.any((p) => p['uid'] == user.uid));
            String? currentUserTeam;
            if (user != null) {
              if (teamA.any((p) => p['uid'] == user.uid)) {
                currentUserTeam = 'A';
              } else if (teamB.any((p) => p['uid'] == user.uid)) {
                currentUserTeam = 'B';
              }
            }
            final bool isPublic = lobbyData['isPublic'] ?? false;

            return Scaffold(
              backgroundColor: colors.background,
              appBar: AppBar(
                backgroundColor: colors.avatarBg,
                title: Row(
                  children: [
                    Expanded(
                      child: Text(lobbyData['name'] ?? 'Maç Lobisi',
                          style: TextStyle(
                              color: colors.accent, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis),
                    ),
                    if (isCreator)
                      IconButton(
                        icon: Icon(Icons.edit, color: colors.accent, size: 20),
                        onPressed: () => _showEditLobbyNameDialog(context, lobbyData['name'] ?? 'Maç Lobisi'),
                        tooltip: 'Lobi Adını Düzenle',
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.only(left: 8),
                      ),
                  ],
                ),
                leading: IconButton(
                  icon: Icon(Icons.arrow_back, color: colors.accent),
                  onPressed: () => Navigator.pop(context),
                ),
                actions: [
                  if (isCreator)
                    IconButton(
                      icon: Icon(Icons.psychology, color: colors.accent),
                      onPressed: () => _showNeededPositionsDialog(context, List<String>.from((lobbyData['neededPositions'] as List?) ?? [])),
                      tooltip: 'Aranan Mevkileri Belirle',
                    ),
                  if (isCreator) _buildJoinRequestsIcon(colors),
                  if (isPublic)
                    IconButton(
                      icon: Icon(Icons.share, color: colors.accent),
                      onPressed: _shareLobbyLink,
                      tooltip: 'Lobi Linkini Paylaş',
                    ),
                  GestureDetector(
                    onTap: () => _showInviteFriendsDialog(theme, colors, allPlayers),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          colors: [colors.accent.withOpacity(0.2), colors.accent.withOpacity(0.1)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colors.accent.withOpacity(0.2),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Icon(Icons.group_add, color: colors.accent),
                    ),
                  ),
                  IconButton(
                    icon: Icon(_fieldOpen ? Icons.fullscreen_exit : Icons.fullscreen, color: colors.accent),
                    onPressed: _toggleFieldOpen,
                    tooltip: _fieldOpen ? 'Sahayı Gizle' : 'Sahayı Göster',
                  ),
                  if (isCreator)
                    IconButton(
                      icon: Icon(Icons.close, color: theme.colorScheme.error),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            backgroundColor: colors.cardBackground,
                            title: Text('Lobiyi Kapat', style: TextStyle(color: colors.primaryText)),
                            content: Text('Lobiyi kapatmak istediğinizden emin misiniz? Bu işlem geri alınamaz.', style: TextStyle(color: colors.secondaryText)),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: Text('Kapat', style: TextStyle(color: theme.colorScheme.error)),
                              ),
                            ],
                          ),
                        );

                        if (confirmed == true) {
                          await _lobbyRef.delete();
                          Navigator.pop(context);
                        }
                      },
                      tooltip: 'Lobiyi Kapat',
                    ),
                ],
              ),
              floatingActionButton: isPlayerInTeam
                  ? FloatingActionButton(
                      onPressed: () => _showChatBottomSheet(colors),
                      backgroundColor: colors.accent,
                      child: const Icon(Icons.chat, color: Colors.white),
                    )
                  : null,
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    if (matchDate != null)
                      Card(
                        elevation: 4,
                        margin: const EdgeInsets.all(16.0),
                        color: colors.cardBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15.0),
                          side: BorderSide(color: colors.accent.withOpacity(0.5), width: 1),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.calendar_today, color: colors.accent, size: 24),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Maç Tarihi",
                                        style: TextStyle(
                                          color: colors.secondaryText,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        DateFormat.yMMMMd('tr_TR').format(matchDate),
                                        style: TextStyle(
                                          color: colors.primaryText,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Icon(Icons.access_time, color: colors.accent, size: 24),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Maç Saati",
                                        style: TextStyle(
                                          color: colors.secondaryText,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$startTime - $endTime',
                                        style: TextStyle(
                                          color: colors.primaryText,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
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
                    _buildCountdownWidget(colors, lobbyData, matchDate, startTime),
                    _buildFootballField(colors, theme, teamA, teamB, currentUserTeam),
                    if (isCreator) _buildAdminControls(colors, matchType),
                    SizedBox(
                      height: _fieldOpen ? 350 : 450,
                      child: Row(
                        children: [
                          _buildTeamList(colors, theme, teamAName, teamA, 'A', isCreator, allPlayers.length, matchType),
                          _buildTeamList(colors, theme, teamBName, teamB, 'B', isCreator, allPlayers.length, matchType),
                        ],
                      ),
                    ),
                    if (isPlayerInTeam)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: hasPaid
                                ? _toggleReady
                                : () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Hazır olmak için önce ödeme yapmalısınız.'),
                                        backgroundColor: theme.colorScheme.error,
                                      ),
                                    );
                                  },
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text("HAZIRIM"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: hasPaid ? Colors.orange : Colors.grey,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ),
                    FutureBuilder<DocumentSnapshot>(
                      future: _firestore.collection('venues').doc(venueId).get(),
                      builder: (context, venueSnapshot) {
                        if (venueSnapshot.connectionState == ConnectionState.waiting) {
                          return Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                CircularProgressIndicator(color: colors.accent),
                                const SizedBox(height: 10),
                                Text('Ücret hesaplanıyor...', style: TextStyle(color: colors.secondaryText)),
                              ],
                            ),
                          );
                        }

                        if (!venueSnapshot.hasData || !venueSnapshot.data!.exists) {
                          return Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              'Mekan fiyat bilgisi alınamadı.',
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          );
                        }

                        final venueData = venueSnapshot.data!.data() as Map<String, dynamic>;
                        final double venuePrice = (venueData['price'] ?? 0).toDouble();
                        
                        int divisor;
                        if (matchType == '7v7') {
                          divisor = 14;
                        } else if (matchType == '6v6') {
                          divisor = 12;
                        } else {
                          divisor = playerCount > 0 ? playerCount : 1;
                        }
                        
                        final double pricePerPerson = (venuePrice > 0 && divisor > 0) ? venuePrice / divisor : 0;
                        final double depositAmount = (venuePrice > 0) ? (venuePrice / 14) * 2 : 0;

                        return Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Text(
                                'Depozito: ${depositAmount.toStringAsFixed(2)} ₺',
                                style: TextStyle(
                                  color: colors.primaryText,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Kişi Başı Ücret: ${pricePerPerson.toStringAsFixed(2)} ₺',
                                style: TextStyle(
                                  color: colors.primaryText,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                               if (pricePerPerson > 0)
                                ElevatedButton(
                                  onPressed: () {
                                    if (user == null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Ödeme yapmak için giriş yapmalısınız.'),
                                          backgroundColor: theme.colorScheme.error,
                                        ),
                                      );
                                      return;
                                    }
                                   
                                    _showPaymentDialog(pricePerPerson, allPlayers, venueId, colors);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colors.accent,
                                    foregroundColor: colors.avatarBg,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                      horizontal: 24,
                                    ),
                                  ),
                                  child: const Text(
                                    'Ödeme Yap',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildJoinRequestsIcon(AppColors colors) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('joinRequests')
          .where('lobbyId', isEqualTo: widget.lobbyId)
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return IconButton(
            icon: Icon(Icons.notifications_none, color: colors.accent),
            onPressed: () => _showJoinRequestsDialog([]),
          );
        }

        final requests = snapshot.data!.docs;
        return Stack(
          children: [
            IconButton(
              icon: Icon(Icons.notifications, color: colors.accent),
              onPressed: () => _showJoinRequestsDialog(requests),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                child: Text(
                  '${requests.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showJoinRequestsDialog(List<QueryDocumentSnapshot> requests) async {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: colors.cardBackground,
          title: Text('Katılma İstekleri', style: TextStyle(color: colors.primaryText)),
          content: SizedBox(
            width: double.maxFinite,
            child: requests.isEmpty
                ? Text('Bekleyen istek yok.', style: TextStyle(color: colors.secondaryText))
                : ListView.builder(
              shrinkWrap: true,
              itemCount: requests.length,
              itemBuilder: (context, index) {
                final request = requests[index];
                final data = request.data() as Map<String, dynamic>;
                final requesterName = data['requesterName'] ?? 'Bilinmeyen';
                final requesterId = data['requesterId'];

                return ListTile(
                  title: Text(requesterName, style: TextStyle(color: colors.primaryText)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.person_search, color: colors.accent),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ShowProfileScreen(userId: requesterId),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () {
                          _acceptJoinRequest(request.id, requesterId, requesterName);
                          Navigator.pop(context);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () {
                          _declineJoinRequest(request.id);
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Kapat', style: TextStyle(color: colors.accent)),
            )
          ],
        );
      },
    );
  }

  Future<void> _acceptJoinRequest(String requestId, String requesterId, String requesterName) async {
    final lobbySnapshot = await _lobbyRef.get();
    final lobbyData = lobbySnapshot.data() as Map<String, dynamic>;
    final List<dynamic> teamA = lobbyData['teamA'] ?? [];
    final List<dynamic> teamB = lobbyData['teamB'] ?? [];

    if (teamA.length <= teamB.length) {
      await _joinTeam('A', userId: requesterId, username: requesterName);
    } else {
      await _joinTeam('B', userId: requesterId, username: requesterName);
    }

    await _firestore.collection('joinRequests').doc(requestId).delete();
  }

  Future<void> _declineJoinRequest(String requestId) async {
    await _firestore.collection('joinRequests').doc(requestId).delete();
  }

  Widget _buildAdminControls(AppColors colors, String currentMatchType) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      color: colors.avatarBg,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Maç Türü: ', style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
          const SizedBox(width: 10),
          DropdownButton<String>(
            value: currentMatchType,
            dropdownColor: colors.cardBackground,
            style: TextStyle(color: colors.accent, fontWeight: FontWeight.bold),
            icon: Icon(Icons.arrow_downward, color: colors.accent),
            underline: Container(height: 2, color: colors.accent),
            onChanged: (String? newValue) {
              _updateMatchType(newValue);
            },
            items: <String>['5v5', '6v6', '7v7', '8v8', '9v9', '10v10']
                .map<DropdownMenuItem<String>>((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFootballField(AppColors colors, ThemeData theme, List<dynamic> teamA, List<dynamic> teamB, String? currentUserTeam) {
    List<Widget> playerMarkers = [];
    if (currentUserTeam == 'A') {
      playerMarkers.addAll(teamA.map((player) => _buildPlayerMarker(colors, theme, player, true, key: ValueKey(player['uid']))));
    } else if (currentUserTeam == 'B') {
      playerMarkers.addAll(teamB.map((player) => _buildPlayerMarker(colors, theme, player, false, key: ValueKey(player['uid']))));
    } else {
      playerMarkers.addAll(teamA.map((player) => _buildPlayerMarker(colors, theme, player, true, key: ValueKey(player['uid']))));
      playerMarkers.addAll(teamB.map((player) => _buildPlayerMarker(colors, theme, player, false, key: ValueKey(player['uid']))));
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      child: Container(
        height: _fieldOpen ? 280 : 0,
        margin: _fieldOpen ? const EdgeInsets.all(16) : EdgeInsets.zero,
        child: AnimatedBuilder(
          animation: Listenable.merge([_drawController, _neonController]),
          builder: (context, child) {
            return CustomPaint(
              painter: FootballFieldPainter(
                colors: colors,
                theme: theme,
                animationValue: _drawController.value,
                glowValue: _neonController.value,
              ),
              child: Stack(
                children: playerMarkers,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPlayerMarker(AppColors colors, ThemeData theme, Map<String, dynamic> player, bool isTeamA, {Key? key}) {
    final user = _auth.currentUser;
    final bool isMe = user != null && user.uid == player['uid'];
    final position = player['position'] ?? 'ST';
    final offset = _getPositionOffset(position, isTeamA);

    return AnimatedPositioned(
      key: key,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
      left: offset.dx,
      top: offset.dy,
      child: GestureDetector(
        onTap: isMe ? () => _showPositionSelectorDialog(colors) : null,
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (isTeamA ? Colors.blue[700] : Colors.red[700])?.withOpacity(0.8),
                border: Border.all(
                  color: player['ready'] == true ? Colors.greenAccent : colors.primaryText,
                  width: isMe ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isTeamA ? Colors.blue : Colors.red).withOpacity(_neonController.value * 0.7),
                    blurRadius: 12,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  position,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              player['username'] ?? '',
              style: TextStyle(color: colors.primaryText, fontSize: 10, fontWeight: FontWeight.w600),
            )
          ],
        ),
      ),
    );
  }

  void _showPositionSelectorDialog(AppColors colors) {
    final positions = ['GK', 'CB', 'LB', 'RB', 'CDM', 'CM', 'CAM', 'LM', 'RM', 'LW', 'RW', 'ST'];
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Mevkini Seç',
                style: TextStyle(color: colors.accent, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: positions.map((pos) {
                  return GestureDetector(
                    onTap: () => _changePosition(pos),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.avatarBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        pos,
                        style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Offset _getPositionOffset(String position, bool isTeamA) {
    final fieldWidth = MediaQuery.of(context).size.width - 32;
    final fieldHeight = 280.0;

    const positionMap = {
      'GK': {'x': 0.08, 'y': 0.5},
      'CB': {'x': 0.2, 'y': 0.5},
      'LB': {'x': 0.22, 'y': 0.2},
      'RB': {'x': 0.22, 'y': 0.8},
      'CDM': {'x': 0.35, 'y': 0.5},
      'CM': {'x': 0.48, 'y': 0.5},
      'CAM': {'x': 0.6, 'y': 0.5},
      'LM': {'x': 0.5, 'y': 0.15},
      'RM': {'x': 0.5, 'y': 0.85},
      'LW': {'x': 0.7, 'y': 0.2},
      'RW': {'x': 0.7, 'y': 0.8},
      'ST': {'x': 0.8, 'y': 0.5},
    };

    final mirroredPositionMap = {
      'GK': 'GK',
      'CB': 'CB',
      'LB': 'RB',
      'RB': 'LB',
      'CDM': 'CDM',
      'CM': 'CM',
      'CAM': 'CAM',
      'LM': 'RM',
      'RM': 'LM',
      'LW': 'RW',
      'RW': 'LW',
      'ST': 'ST',
    };

    final pos = isTeamA ? position : mirroredPositionMap[position] ?? position;
    final factors = positionMap[pos] ?? {'x': 0.5, 'y': 0.5};

    double xFactor = factors['x']!;
    if (!isTeamA) {
      xFactor = 1.0 - xFactor;
    }

    return Offset(fieldWidth * xFactor - 20, fieldHeight * factors['y']! - 20);
  }

  Widget _buildTeamList(AppColors colors, ThemeData theme, String teamName, List<dynamic> players, String team, bool isCreator, int totalPlayers, String matchType) {
    final user = _auth.currentUser;
    bool isCurrentUserInThisTeam = user != null && players.any((p) => p['uid'] == user.uid);
    final maxPlayersPerTeam = int.tryParse(matchType.split('v')[0]) ?? 6;

    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.secondaryBackground.withOpacity(0.5)),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    '$teamName (${players.length})',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: colors.accent,
                        fontWeight: FontWeight.bold,
                        fontSize: 18),
                  ),
                ),
                if (isCreator)
                  IconButton(
                    icon: Icon(Icons.edit, color: colors.accent, size: 22),
                    onPressed: () => _showEditTeamNameDialog(colors, theme, team, teamName),
                    tooltip: 'Takım İsmini Değiştir',
                  ),
              ],
            ),
            Divider(color: colors.primaryText.withOpacity(0.2)),
            Expanded(
              child: ListView.builder(
                itemCount: players.length,
                itemBuilder: (context, i) {
                  final player = players[i];
                  bool isCurrentUser = user != null && player['uid'] == user.uid;
                  return Card(
                    color: isCurrentUser ? colors.secondaryBackground : colors.cardBackground,
                    elevation: isCurrentUser ? 4 : 1,
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    child: ListTile(
                      leading: Icon(
                        Icons.person,
                        color: player['ready'] == true ? Colors.greenAccent : colors.secondaryText,
                        size: 30,
                      ),
                      title: Text(player['username'] ?? 'Oyuncu',
                          style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        'Mevki: ${player['position'] ?? 'N/A'} - Beceri: ${player['skillLevel'] ?? 'N/A'}',
                        style: TextStyle(color: colors.secondaryText, fontSize: 12),
                      ),
                      trailing: player['ready'] == true
                          ? const Icon(Icons.check_circle, color: Colors.greenAccent)
                          : null,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            if (!isCurrentUserInThisTeam && players.length < maxPlayersPerTeam)
              ElevatedButton(
                onPressed: () => _joinTeam(team),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: colors.avatarBg,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Bu Takıma Katıl', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
          ],
        ),
      ),
    );
  }

  void _showEditTeamNameDialog(AppColors colors, ThemeData theme, String team, String currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.cardBackground,
        title: Text('Takım İsmini Değiştir', style: TextStyle(color: colors.primaryText)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: colors.primaryText),
          decoration: InputDecoration(
            hintText: 'Yeni takım ismi',
            hintStyle: TextStyle(color: colors.secondaryText),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colors.accent, width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colors.primaryText.withOpacity(0.3), width: 1),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
          ),
          TextButton(
            onPressed: () {
              _updateTeamName(team, controller.text);
              Navigator.pop(context);
            },
            child: Text('Kaydet', style: TextStyle(color: colors.accent)),
          ),
        ],
      ),
    );
  }
}

class FootballFieldPainter extends CustomPainter {
  final AppColors colors;
  final ThemeData theme;
  final double animationValue;
  final double glowValue;

  FootballFieldPainter({required this.colors, required this.theme, required this.animationValue, required this.glowValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final glowPaint = Paint()
      ..color = colors.accent.withOpacity(0.3 + glowValue * 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final greenPaint = Paint()
      ..color = theme.brightness == Brightness.dark
          ? const Color(0xFF0D1F1C)
          : const Color(0xFFE0F2F1)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(0, 0, size.width, size.height), const Radius.circular(12)),
        greenPaint);

    final outerPath = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(10, 10, size.width - 20, size.height - 20),
          const Radius.circular(8)));

    final midLinePath = Path()
      ..moveTo(size.width / 2, 10)
      ..lineTo(size.width / 2, size.height - 10);

    final centerCirclePath = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(size.width / 2, size.height / 2), radius: 30));

    final leftGoalPath = Path()
      ..addRect(Rect.fromLTWH(10, size.height / 2 - 40, 30, 80));

    final rightGoalPath = Path()
      ..addRect(Rect.fromLTWH(size.width - 40, size.height / 2 - 40, 30, 80));

    _drawAnimatedPath(canvas, outerPath, paint, glowPaint, animationValue, 0.0, 0.4);
    _drawAnimatedPath(canvas, midLinePath, paint, glowPaint, animationValue, 0.2, 0.6);
    _drawAnimatedPath(canvas, centerCirclePath, paint, glowPaint, animationValue, 0.4, 0.8);
    _drawAnimatedPath(canvas, leftGoalPath, paint, glowPaint, animationValue, 0.7, 1.0);
    _drawAnimatedPath(canvas, rightGoalPath, paint, glowPaint, animationValue, 0.75, 1.0);
  }

  void _drawAnimatedPath(Canvas canvas, Path path, Paint paint, Paint glowPaint,
      double progress, double start, double end) {
    final segmentProgress = ((progress - start) / (end - start)).clamp(0.0, 1.0);
    if (segmentProgress <= 0) return;

    final pathMetric = path.computeMetrics().first;
    final animatedPath =
    pathMetric.extractPath(0.0, pathMetric.length * segmentProgress);

    canvas.drawPath(animatedPath, glowPaint);
    canvas.drawPath(animatedPath, paint);
  }

  @override
  bool shouldRepaint(covariant FootballFieldPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.glowValue != glowValue ||
        oldDelegate.colors != colors ||
        oldDelegate.theme != theme;
  }
}

class CountdownTimerWidget extends StatefulWidget {
  final DateTime deadline;
  final AppColors colors;

  const CountdownTimerWidget({Key? key, required this.deadline, required this.colors}) : super(key: key);

  @override
  _CountdownTimerWidgetState createState() => _CountdownTimerWidgetState();
}

class _CountdownTimerWidgetState extends State<CountdownTimerWidget> {
  Timer? _timer;
  Duration? _timeRemaining;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      final remaining = widget.deadline.difference(now);
      if (mounted) {
        if (remaining.isNegative) {
          setState(() {
            _timeRemaining = Duration.zero;
            _timer?.cancel();
          });
        } else {
          setState(() {
            _timeRemaining = remaining;
          });
        }
      }
    });
  }

  @override
  void didUpdateWidget(CountdownTimerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.deadline != oldWidget.deadline) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }

  @override
  Widget build(BuildContext context) {
    if (_timeRemaining == null || _timeRemaining!.isNegative) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      color: widget.colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15.0),
        side: BorderSide(color: Colors.orangeAccent.withOpacity(0.7), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.timer, color: Colors.orangeAccent, size: 24),
            const SizedBox(width: 12),
            Column(
              children: [
                Text(
                  'Lobi Kapanışına Kalan Süre',
                  style: TextStyle(
                    color: widget.colors.secondaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDuration(_timeRemaining!),
                  style: TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}