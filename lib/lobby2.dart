import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'lobby.dart';
import 'theme/app_theme.dart';

class LobbyListScreen extends StatefulWidget {
  const LobbyListScreen({super.key});

  @override
  State<LobbyListScreen> createState() => _LobbyListScreenState();
}

class _LobbyListScreenState extends State<LobbyListScreen> with TickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late AnimationController _headerAnimationController;
  late Animation<double> _headerAnimation;

  @override
  void initState() {
    super.initState();
    _headerAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _headerAnimation = CurvedAnimation(
      parent: _headerAnimationController,
      curve: Curves.easeOutCubic,
    );
    _headerAnimationController.forward();
  }

  @override
  void dispose() {
    _headerAnimationController.dispose();
    super.dispose();
  }

  // --- LOBİ TIKLAMA MANTIĞI ---
  Future<void> _handleLobbyTap(
      String lobbyId,
      String lobbyOwnerId,
      List<dynamic> teamA,
      List<dynamic> teamB,
      ) async {
    final user = _auth.currentUser;
    if (user == null) {
      _showSnackBar('İşlem yapmak için giriş yapmalısınız.', isError: true);
      return;
    }

    final currentUserIsOwner = user.uid == lobbyOwnerId;
    final currentUserInLobby = teamA.contains(user.uid) || teamB.contains(user.uid);

    if (currentUserIsOwner || currentUserInLobby) {
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              LobbyScreen(lobbyId: lobbyId),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0);
            const end = Offset.zero;
            const curve = Curves.easeInOutCubic;
            var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
            var offsetAnimation = animation.drive(tween);
            return SlideTransition(position: offsetAnimation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    } else {
      await _showJoinRequestConfirmation(lobbyId, lobbyOwnerId);
    }
  }

  // --- İSTEK ONAY DİYALOĞU ---
  Future<void> _showJoinRequestConfirmation(String lobbyId, String lobbyOwnerId) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        final colors = theme.extension<AppColors>()!;
        return ScaleTransition(
          scale: CurvedAnimation(
            parent: AnimationController(
              vsync: this,
              duration: const Duration(milliseconds: 300),
            )..forward(),
            curve: Curves.easeOutBack,
          ),
          child: AlertDialog(
            backgroundColor: colors.cardBackground,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.send_rounded, color: colors.accent, size: 24),
                ),
                const SizedBox(width: 12),
                Text(
                  'Katılma İsteği',
                  style: TextStyle(
                    color: colors.primaryText,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            content: Text(
              'Bu lobiye katılmak için lobi sahibine bir istek göndermek üzeresiniz. Onaylıyor musunuz?',
              style: TextStyle(color: colors.secondaryText, fontSize: 15),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
                onPressed: () => Navigator.of(context).pop(),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('İstek Gönder', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () {
                  Navigator.of(context).pop();
                  _sendJoinRequest(lobbyId, lobbyOwnerId);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // --- KATILMA İSTEĞİ GÖNDERME ---
  Future<void> _sendJoinRequest(String lobbyId, String lobbyOwnerId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final existingRequests = await _firestore
        .collection('joinRequests')
        .where('lobbyId', isEqualTo: lobbyId)
        .where('requesterId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .get();

    if (existingRequests.docs.isNotEmpty) {
      _showSnackBar('Bu lobi için zaten bir katılma isteğiniz var.', isError: true);
      return;
    }

    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    final requesterName = userDoc.data()?['username'] ?? user.displayName ?? 'Anonim';

    await _firestore.collection('joinRequests').add({
      'lobbyId': lobbyId,
      'requesterId': user.uid,
      'requesterName': requesterName,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _createNotificationForOwner(lobbyId, lobbyOwnerId, user.uid);
    _showSnackBar('Lobiye katılma isteğiniz başarıyla gönderildi.', isError: false);
  }

  // --- BİLDİRİM OLUŞTURMA ---
  Future<void> _createNotificationForOwner(
      String lobbyId, String lobbyOwnerId, String requesterId) async {
    if (lobbyOwnerId.isEmpty) return;

    final notificationsRef = _firestore
        .collection('users')
        .doc(lobbyOwnerId)
        .collection('notifications')
        .doc();

    await notificationsRef.set({
      'type': 'lobby_join_request',
      'lobbyId': lobbyId,
      'requesterId': requesterId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // --- SNACKBAR HELPER ---
  void _showSnackBar(String message, {required bool isError}) {
    final colors = Theme.of(context).extension<AppColors>()!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade700 : colors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final currentUser = _auth.currentUser;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colors.background, colors.secondaryBackground],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Animated Header
              FadeTransition(
                opacity: _headerAnimation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, -0.5),
                    end: Offset.zero,
                  ).animate(_headerAnimation),
                  child: Container(
                    margin: const EdgeInsets.all(20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colors.accent.withOpacity(0.15),
                          colors.accent.withOpacity(0.05),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: colors.accent.withOpacity(0.2)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: colors.cardBackground,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: colors.accent.withOpacity(0.2),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => Navigator.pop(context),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Icon(Icons.arrow_back_ios_new, color: colors.accent, size: 20),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShaderMask(
                                shaderCallback: (bounds) => LinearGradient(
                                  colors: [colors.accent, colors.accent.withOpacity(0.7)],
                                ).createShader(bounds),
                                child: const Text(
                                  'AKTİF LOBİLER',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Maç heyecanına katıl! 🔥',
                                style: TextStyle(
                                  color: colors.secondaryText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Lobi Listesi
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('lobbies')
                      .where('isPublic', isEqualTo: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(color: colors.accent, strokeWidth: 3),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.error_outline, color: colors.accent, size: 48),
                              const SizedBox(height: 16),
                              Text(
                                'Lobiler yüklenemedi',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colors.primaryText,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${snapshot.error}',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: colors.secondaryText),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.inbox_outlined, color: colors.secondaryText, size: 64),
                            const SizedBox(height: 16),
                            Text(
                              'Şu anda aktif lobi bulunmuyor',
                              style: TextStyle(
                                fontSize: 16,
                                color: colors.primaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Yeni bir lobi oluşturarak başlayın!',
                              style: TextStyle(fontSize: 14, color: colors.secondaryText),
                            ),
                          ],
                        ),
                      );
                    }

                    final now = DateTime.now();
                    var lobbies = snapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final Timestamp? dateTimestamp = data['date'] as Timestamp?;
                      if (dateTimestamp == null) return false;
                      return dateTimestamp.toDate().isAfter(now.subtract(const Duration(hours: 3)));
                    }).toList();

                    lobbies.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      
                      final aNeeded = (aData['neededPositions'] as List<dynamic>?)?.cast<String>() ?? [];
                      final bNeeded = (bData['neededPositions'] as List<dynamic>?)?.cast<String>() ?? [];
                      
                      final aCategory = aNeeded.isNotEmpty ? '${aNeeded.first} Arayanlar' : 'Diğer Lobiler';
                      final bCategory = bNeeded.isNotEmpty ? '${bNeeded.first} Arayanlar' : 'Diğer Lobiler';
                      
                      // Push "Diğer Lobiler" to the bottom
                      if (aCategory == 'Diğer Lobiler' && bCategory != 'Diğer Lobiler') return 1;
                      if (aCategory != 'Diğer Lobiler' && bCategory == 'Diğer Lobiler') return -1;
                      
                      final catCompare = aCategory.compareTo(bCategory);
                      if (catCompare != 0) return catCompare;

                      final aDate = aData['date'] as Timestamp?;
                      final bDate = bData['date'] as Timestamp?;
                      if (aDate == null || bDate == null) return 0;
                      return aDate.compareTo(bDate);
                    });

                    if (lobbies.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.inbox_outlined, color: colors.secondaryText, size: 64),
                            const SizedBox(height: 16),
                            Text(
                              'Şu anda aktif lobi bulunmuyor',
                              style: TextStyle(
                                fontSize: 16,
                                color: colors.primaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      itemCount: lobbies.length,
                      itemBuilder: (context, index) {
                        final lobby = lobbies[index];
                        final lobbyData = lobby.data() as Map<String, dynamic>;
                        
                        final needed = (lobbyData['neededPositions'] as List<dynamic>?)?.cast<String>() ?? [];
                        final category = needed.isNotEmpty ? '${needed.first} Arayanlar' : 'Diğer Lobiler';
                        
                        bool showHeader = false;
                        if (index == 0) {
                          showHeader = true;
                        } else {
                          final prevData = lobbies[index - 1].data() as Map<String, dynamic>;
                          final prevNeeded = (prevData['neededPositions'] as List<dynamic>?)?.cast<String>() ?? [];
                          final prevCategory = prevNeeded.isNotEmpty ? '${prevNeeded.first} Arayanlar' : 'Diğer Lobiler';
                          showHeader = category != prevCategory;
                        }

                        final lobbyId = lobby.id;
                        final lobbyName = lobbyData['name'] ?? 'İsimsiz Lobi';
                        final lobbyOwnerId = lobbyData['createdBy'] ?? '';

                        final teamA = lobbyData['teamA'] as List<dynamic>? ?? [];
                        final teamB = lobbyData['teamB'] as List<dynamic>? ?? [];
                        final playerCount = teamA.length + teamB.length;

                        final matchType = lobbyData['matchType'] ?? '6v6';
                        final maxPlayersPerTeam = int.tryParse(matchType.split('v')[0]) ?? 6;
                        final totalMaxPlayers = maxPlayersPerTeam * 2;

                        final matchTimestamp = lobbyData['date'] as Timestamp?;
                        final matchDate = matchTimestamp?.toDate();
                        final startTime = lobbyData['startTime'] as String? ?? 'Belirsiz';

                        final bool isPast = matchDate?.isBefore(DateTime.now()) ?? false;

                        String buttonText = isPast ? 'Maç Bitti' : 'İstek Gönder';
                        bool isMemberOrOwner = false;
                        if (currentUser != null) {
                          final isOwner = currentUser.uid == lobbyOwnerId;
                          final isInLobby =
                              teamA.contains(currentUser.uid) || teamB.contains(currentUser.uid);
                          if (isOwner || isInLobby) {
                            buttonText = isPast ? 'Maç Bitti' : 'Lobiye Gir';
                            isMemberOrOwner = true;
                          }
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (showHeader)
                              Padding(
                                padding: const EdgeInsets.only(top: 16.0, bottom: 8.0, left: 4.0),
                                child: Text(
                                  category,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: colors.primaryText,
                                  ),
                                ),
                              ),
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: Duration(milliseconds: 400 + (index * 100)),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return Transform.translate(
                                  offset: Offset(0, 30 * (1 - value)),
                                  child: Opacity(
                                    opacity: value,
                                    child: child,
                                  ),
                                );
                              },
                          child: AnimatedOpacity(
                            opacity: isPast ? 0.5 : 1.0,
                            duration: const Duration(milliseconds: 300),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isPast
                                      ? [
                                    colors.cardBackground,
                                    colors.cardBackground.withOpacity(0.8)
                                  ]
                                      : [
                                    colors.cardBackground,
                                    colors.cardBackground.withOpacity(0.95)
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isMemberOrOwner && !isPast
                                      ? colors.accent.withOpacity(0.3)
                                      : Colors.transparent,
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isMemberOrOwner && !isPast
                                        ? colors.accent.withOpacity(0.15)
                                        : Colors.black.withOpacity(0.08),
                                    blurRadius: 16,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: isPast
                                      ? null
                                      : () => _handleLobbyTap(lobbyId, lobbyOwnerId, teamA, teamB),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      if (isMemberOrOwner && !isPast)
                                                        Container(
                                                          padding: const EdgeInsets.symmetric(
                                                              horizontal: 8, vertical: 4),
                                                          margin: const EdgeInsets.only(right: 8),
                                                          decoration: BoxDecoration(
                                                            color: colors.accent.withOpacity(0.15),
                                                            borderRadius: BorderRadius.circular(6),
                                                          ),
                                                          child: Text(
                                                            'Üye',
                                                            style: TextStyle(
                                                              color: colors.accent,
                                                              fontSize: 10,
                                                              fontWeight: FontWeight.bold,
                                                            ),
                                                          ),
                                                        ),
                                                      Flexible(
                                                        child: Text(
                                                          lobbyName,
                                                          style: TextStyle(
                                                            color: colors.primaryText,
                                                            fontSize: 19,
                                                            fontWeight: FontWeight.bold,
                                                            decoration: isPast
                                                                ? TextDecoration.lineThrough
                                                                : TextDecoration.none,
                                                          ),
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (matchDate != null)
                                              Container(
                                                padding: const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: colors.accent.withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.end,
                                                  children: [
                                                    Text(
                                                      DateFormat.MMMd('tr_TR').format(matchDate),
                                                      style: TextStyle(
                                                        color: colors.accent,
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      startTime,
                                                      style: TextStyle(
                                                        color: colors.secondaryText,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: theme.brightness == Brightness.dark
                                                ? Colors.white.withOpacity(0.05)
                                                : Colors.black.withOpacity(0.03),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.all(8),
                                                    decoration: BoxDecoration(
                                                      color: colors.accent.withOpacity(0.15),
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Icon(
                                                      Icons.people_alt_rounded,
                                                      color: colors.accent,
                                                      size: 18,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        'Oyuncular',
                                                        style: TextStyle(
                                                          color: colors.secondaryText,
                                                          fontSize: 11,
                                                        ),
                                                      ),
                                                      Text(
                                                        '$playerCount / $totalMaxPlayers',
                                                        style: TextStyle(
                                                          color: colors.primaryText,
                                                          fontSize: 14,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(width: 16),
                                                  Container(
                                                    padding: const EdgeInsets.all(8),
                                                    decoration: BoxDecoration(
                                                      color: colors.accent.withOpacity(0.15),
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Icon(
                                                      Icons.shield_rounded,
                                                      color: colors.accent,
                                                      size: 18,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Text(
                                                    matchType,
                                                    style: TextStyle(
                                                      color: colors.primaryText,
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              AnimatedContainer(
                                                duration: const Duration(milliseconds: 300),
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 16, vertical: 10),
                                                decoration: BoxDecoration(
                                                  gradient: isPast
                                                      ? null
                                                      : (isMemberOrOwner
                                                      ? null
                                                      : LinearGradient(
                                                    colors: [
                                                      colors.accent,
                                                      colors.accent.withOpacity(0.8)
                                                    ],
                                                  )),
                                                  color: isPast
                                                      ? colors.secondaryText.withOpacity(0.2)
                                                      : (isMemberOrOwner
                                                      ? Colors.transparent
                                                      : null),
                                                  borderRadius: BorderRadius.circular(12),
                                                  border: isMemberOrOwner && !isPast
                                                      ? Border.all(color: colors.accent, width: 2)
                                                      : null,
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      isPast
                                                          ? Icons.block
                                                          : (isMemberOrOwner
                                                          ? Icons.login_rounded
                                                          : Icons.send_rounded),
                                                      color: isPast
                                                          ? colors.secondaryText
                                                          : (isMemberOrOwner
                                                          ? colors.accent
                                                          : Colors.white),
                                                      size: 16,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      buttonText,
                                                      style: TextStyle(
                                                        color: isPast
                                                            ? colors.secondaryText
                                                            : (isMemberOrOwner
                                                            ? colors.accent
                                                            : Colors.white),
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      );
                      },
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
}