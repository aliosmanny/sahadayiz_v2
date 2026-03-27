import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'show.dart';
import 'theme/app_theme.dart'; // EKLENDİ (Göreli yol)

class MessageScreen extends StatefulWidget {
  final String friendId;
  final String friendName;

  const MessageScreen({
    super.key,
    required this.friendId,
    required this.friendName,
  });

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // SİLİNDİ: Modern Renk Paleti bloğu
  // static const Color deepGreen = Color(0xFF1A1D29);
  // ...

  void _sendMessage() async {
    // ... (Bu fonksiyon renk kullanmadığı için aynı kalır)
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final chatDocId = _getChatDocId(currentUser.uid, widget.friendId);
    final messagesRef = _firestore.collection('chats').doc(chatDocId).collection('messages');

    await messagesRef.add({
      'text': message,
      'senderId': currentUser.uid,
      'timestamp': FieldValue.serverTimestamp(),
    });

    _messageController.clear();
  }

  String _getChatDocId(String userId1, String userId2) {
    // ... (Bu fonksiyon renk kullanmadığı için aynı kalır)
    return userId1.hashCode <= userId2.hashCode
        ? '${userId1}_$userId2'
        : '${userId2}_$userId1';
  }

  @override
  Widget build(BuildContext context) {
    // EKLENDİ: Gerekli tema verilerini al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    final currentUser = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ShowProfileScreen(userId: widget.friendId),
              ),
            );
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: colors.accent.withOpacity(0.2), // GÜNCELLENDİ
                child: Text(
                  widget.friendName.isNotEmpty ? widget.friendName[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: colors.accent, // GÜNCELLENDİ
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                widget.friendName,
                style: TextStyle(
                  color: colors.accent, // GÜNCELLENDİ
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
        backgroundColor: colors.background, // GÜNCELLENDİ
        elevation: 0,
        iconTheme: IconThemeData(color: colors.accent), // GÜNCELLENDİ
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colors.background, colors.secondaryBackground.withOpacity(0.6)], // GÜNCELLENDİ
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('chats')
                    .doc(_getChatDocId(currentUser!.uid, widget.friendId))
                    .collection('messages')
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Bir hata oluştu.',
                        style: TextStyle(color: colors.secondaryText), // GÜNCELLENDİ
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(color: colors.accent), // GÜNCELLENDİ
                    );
                  }

                  final messages = snapshot.data!.docs;

                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 64,
                            color: colors.primaryText.withOpacity(0.3), // GÜNCELLENDİ
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Henüz mesaj yok',
                            style: TextStyle(
                              color: colors.secondaryText, // GÜNCELLENDİ
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'İlk mesajı göndererek sohbete başla!',
                            style: TextStyle(
                              color: colors.secondaryText.withOpacity(0.7), // GÜNCELLENDİ
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final isMe = message['senderId'] == currentUser.uid;
                      return _buildMessageBubble(message['text'], isMe);
                    },
                  );
                },
              ),
            ),
            _buildMessageComposer(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(String text, bool isMe) {
    // EKLENDİ: Renkleri al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          // GÜNCELLENDİ
          color: isMe ? colors.accent : colors.cardBackground.withOpacity(0.8),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              // GÜNCELLENDİ: Temaya duyarlı gölge
              color: theme.brightness == Brightness.dark
                  ? Colors.black.withOpacity(0.2)
                  : Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          text,
          style: TextStyle(
            // GÜNCELLENDİ
            color: isMe ? colors.avatarBg : colors.primaryText.withOpacity(0.95),
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildMessageComposer() {
    // EKLENDİ: Renkleri al
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.cardBackground.withOpacity(0.95), // GÜNCELLENDİ
        border: Border(
          top: BorderSide(color: colors.accent.withOpacity(0.2), width: 1), // GÜNCELLENDİ
        ),
        boxShadow: [
          BoxShadow(
            // GÜNCELLENDİ: Temaya duyarlı gölge
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.3)
                : Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.avatarBg, // GÜNCELLENDİ
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: colors.primaryText.withOpacity(0.1)), // GÜNCELLENDİ
                ),
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: 'Mesajınızı yazın...',
                    hintStyle: TextStyle(color: colors.secondaryText), // GÜNCELLENDİ
                    border: InputBorder.none,
                  ),
                  style: TextStyle(color: colors.primaryText), // GÜNCELLENDİ
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: colors.accent, // GÜNCELLENDİ
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colors.accent.withOpacity(0.3), // GÜNCELLENDİ
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                icon: Icon(Icons.send_rounded, color: colors.avatarBg, size: 22), // GÜNCELLENDİ
                onPressed: _sendMessage,
                tooltip: 'Gönder',
              ),
            ),
          ],
        ),
      ),
    );
  }
}