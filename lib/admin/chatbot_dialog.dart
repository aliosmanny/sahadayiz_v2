import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:sahadayiz2/theme/app_theme.dart';

class ChatbotDialog extends StatefulWidget {
  final String venueId;
  final double thisMonthRevenue;
  final double thisWeekRevenue;

  const ChatbotDialog({
    super.key,
    required this.venueId,
    required this.thisMonthRevenue,
    required this.thisWeekRevenue,
  });

  @override
  State<ChatbotDialog> createState() => _ChatbotDialogState();
}

class _ChatbotDialogState extends State<ChatbotDialog> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [
    {
      "sender": "bot",
      "text": "Merhaba! Ben SahaAI, sana nasıl yardımcı olabilirim?",
      "quick_replies": ["Maç Ekle", "Bu Aylık Kazanç", "Bu Haftalık Kazanç", "Bugünkü Maçlar", "Sistem İstatistikleri", "Aktif Turnuvalar"],
    }
  ];
  bool _isThinking = false;
  String _bookingStage = "idle";
  DateTime? _selectedDate;
  String? _selectedTimeSlot;

  void _handleQuickReply(String reply) {
    setState(() {
      _messages.add({"sender": "user", "text": reply});
      final lastMessage = _messages.firstWhere((msg) => msg.containsKey("quick_replies"), orElse: () => {});
      lastMessage.remove("quick_replies");
    });

    final lowercaseReply = reply.toLowerCase();

    // Hızlı komut ve anahtar kelime denetimleri (NLP/NLU)
    if (lowercaseReply.contains("iptal") || lowercaseReply.contains("vazgeç")) {
      setState(() {
        _bookingStage = "idle";
        _selectedDate = null;
        _selectedTimeSlot = null;
        _messages.add({
          "sender": "bot",
          "text": "İşlem iptal edildi. Başka nasıl yardımcı olabilirim?",
        });
      });
      return;
    }

    if (lowercaseReply.contains("özet") || lowercaseReply.contains("istatistik") || lowercaseReply.contains("ne kadar") || reply == "Sistem İstatistikleri") {
      _showStats();
      return;
    }

    if ((lowercaseReply.contains("bugün") && lowercaseReply.contains("maç")) || reply == "Bugünkü Maçlar") {
      if (_bookingStage != "select_date") { // Sadece tarih seçme aşamasında değilse maçları göster.
        _showTodaysMatches();
        return;
      }
    }

    if (lowercaseReply.contains("turnuva") || reply == "Aktif Turnuvalar") {
      _showTournaments();
      return;
    }

    if (reply == "Maç Ekle" || lowercaseReply.contains("maç ekle")) {
      setState(() {
        _bookingStage = "select_date";
        _messages.add({
          "sender": "bot",
          "text": "Harika! Lütfen maç için bir tarih seçin:",
          "quick_replies": ["Bugün", "Yarın", "Tarih Seç"],
        });
      });
    } else if (["Bugün", "Yarın"].contains(reply)) {
      _selectedDate = reply == "Bugün" ? DateTime.now() : DateTime.now().add(const Duration(days: 1));
      _askForTime();
    } else if (reply == "Tarih Seç") {
      _selectDate();
    } else if (reply == "Bu Aylık Kazanç" || reply.toLowerCase().contains('aylık kazanç')) {
      setState(() {
        _messages.add({
          "sender": "bot",
          "text": "Bu aylık kazancınız: ₺${widget.thisMonthRevenue.toStringAsFixed(2)}",
        });
      });
    } else if (reply == "Bu Haftalık Kazanç" || reply.toLowerCase().contains('haftalık kazanç')) {
      setState(() {
        _messages.add({
          "sender": "bot",
          "text": "Bu haftalık kazancınız: ₺${widget.thisWeekRevenue.toStringAsFixed(2)}",
        });
      });
    } else if (_bookingStage == "ask_lobby_name") {
      _bookMatch(_selectedDate!, _selectedTimeSlot!, reply);
    } else {
      // Handle free text input
      final dateRegExp = RegExp(r"(\d{2})\.(\d{2})\.(\d{4})");
      final timeRegExp = RegExp(r"(\d{2}):(\d{2})");
      
      final dateMatch = dateRegExp.firstMatch(reply);
      final timeMatches = timeRegExp.allMatches(reply).toList();

      if (dateMatch != null && timeMatches.length == 2) {
        try {
          final day = int.parse(dateMatch.group(1)!);
          final month = int.parse(dateMatch.group(2)!);
          final year = int.parse(dateMatch.group(3)!);
          
          final startHour = int.parse(timeMatches[0].group(1)!);
          final startMinute = int.parse(timeMatches[0].group(2)!);
          
          final endHour = int.parse(timeMatches[1].group(1)!);
          final endMinute = int.parse(timeMatches[1].group(2)!);

          final date = DateTime(year, month, day);
          final time = '${startHour.toString().padLeft(2, '0')}:${startMinute.toString().padLeft(2, '0')} - ${endHour.toString().padLeft(2, '0')}:${endMinute.toString().padLeft(2, '0')}';
          
          _selectedDate = date;
          _selectedTimeSlot = time;
          _askForLobbyName();
        } catch (e) {
          setState(() {
            _messages.add({
              "sender": "bot",
              "text": "Tarih veya saat formatı hatalı. Lütfen 'GG.AA.YYYY saat SS:DD-SS:DD' formatında girin.",
            });
          });
        }
      } else {
        setState(() {
          _messages.add({
            "sender": "bot",
            "text": "Üzgünüm, bu formatı anlayamadım. Lütfen 'GG.AA.YYYY saat SS:DD-SS:DD' formatında bir tarih ve saat girin veya hızlı yanıtlardan birini seçin.",
          });
        });
      }
    }
  }

  Future<void> _showStats() async {
    setState(() {
      _isThinking = true;
      _messages.add({"sender": "bot", "text": "", "is_thinking": true});
    });

    try {
      final futures = await Future.wait([
        FirebaseFirestore.instance.collection('users').count().get(),
        FirebaseFirestore.instance.collection('teams').count().get(),
        FirebaseFirestore.instance.collection('matches').count().get(),
        FirebaseFirestore.instance.collection('tournaments').count().get(),
      ]);

      final usersCount = futures[0].count;
      final teamsCount = futures[1].count;
      final matchesCount = futures[2].count;
      final tournamentsCount = futures[3].count;

      setState(() {
        _messages.removeLast();
        _messages.add({
          "sender": "bot",
          "text": "📊 Sistem İstatistikleri:\n👥 $usersCount Kayıtlı Kullanıcı\n🛡️ $teamsCount Takım\n⚽ $matchesCount Oynanmış/Planlanmış Maç\n🏆 $tournamentsCount Turnuva\n\nEk bir sorunuz var mı?",
          "quick_replies": ["Bugünkü Maçlar", "Aktif Turnuvalar", "Maç Ekle"],
        });
      });
    } catch (e) {
      if(mounted) {
        setState(() {
          _messages.removeLast();
          _messages.add({"sender": "bot", "text": "İstatistikler alınırken bir hata oluştu."});
        });
      }
    } finally {
      if(mounted) setState(() => _isThinking = false);
    }
  }

  Future<void> _showTodaysMatches() async {
    setState(() {
      _isThinking = true;
      _messages.add({"sender": "bot", "text": "", "is_thinking": true});
    });

    try {
      final now = DateTime.now();
      final dayStart = DateTime(now.year, now.month, now.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      final lobbiesSnap = await FirebaseFirestore.instance
          .collection('lobbies')
          .where('venueId', isEqualTo: widget.venueId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
          .where('date', isLessThan: Timestamp.fromDate(dayEnd))
          .get();

      if (lobbiesSnap.docs.isEmpty) {
        setState(() {
          _messages.removeLast();
          _messages.add({"sender": "bot", "text": "Bugün bu testiste henüz planlanmış bir lobi veya maç bulunmuyor. Bir tane eklemek ister misiniz?",
                         "quick_replies": ["Maç Ekle", "Sistem İstatistikleri"]});
        });
        return;
      }

      final List<String> matchDetails = [];
      for (final doc in lobbiesSnap.docs) {
        final data = doc.data();
        final startTime = data['startTime'] ?? '?';
        final endTime = data['endTime'] ?? '?';
        final name = data['name'] ?? 'Bilinmeyen Lobi';
        matchDetails.add("🕒 $startTime-$endTime | Lobi: $name");
      }
      
      matchDetails.sort();

      setState(() {
        _messages.removeLast();
        _messages.add({"sender": "bot", "text": "Bugün yapılacak maçlar:\n\n${matchDetails.join('\n')}"});
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.removeLast();
          _messages.add({"sender": "bot", "text": "Maçlar alınırken bir hata oluştu."});
        });
      }
    } finally {
      if (mounted) setState(() => _isThinking = false);
    }
  }

  Future<void> _showTournaments() async {
    setState(() {
      _isThinking = true;
      _messages.add({"sender": "bot", "text": "", "is_thinking": true});
    });

    try {
      final snap = await FirebaseFirestore.instance
          .collection('tournaments')
          .get();

      if (snap.docs.isEmpty) {
        setState(() {
          _messages.removeLast();
          _messages.add({"sender": "bot", "text": "Sistemde hiç turnuva bulunmuyor."});
        });
        return;
      }

      final List<String> details = [];
      for (final doc in snap.docs) {
        final data = doc.data();
        final name = data['name'] ?? 'Bilinmeyen Turnuva';
        final status = data['status'] ?? '';
        final teams = List<dynamic>.from(data['teams'] ?? []);
        final maxTeams = data['teamCount'] ?? 0;
        
        String statusText = status == 'draft' ? 'Taslak' : (status == 'completed' ? 'Tamamlandı' : 'Aktif/Fikstür Oluşturuldu');
        
        details.add("🏆 $name ($statusText)\n  Takımlar: ${teams.length}/$maxTeams");
      }

      setState(() {
        _messages.removeLast();
        _messages.add({"sender": "bot", "text": "Sistemdeki Turnuvalar:\n\n${details.join('\n\n')}"});
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.removeLast();
          _messages.add({"sender": "bot", "text": "Turnuvalar alınırken bir hata oluştu."});
        });
      }
    } finally {
      if (mounted) setState(() => _isThinking = false);
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        final theme = Theme.of(context);
        final colors = theme.extension<AppColors>()!;
        return Theme(
          data: theme.copyWith(
            colorScheme: ColorScheme.light(
              primary: colors.accent,
              onPrimary: colors.avatarBg,
              surface: colors.cardBackground,
              onSurface: colors.primaryText,
            ),
            dialogBackgroundColor: colors.cardBackground,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      _selectedDate = picked;
      _askForTime();
    }
  }

  Future<List<int>> _getBookedHours(DateTime date) async {
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    // Query both lobbies and matches to be safe
    final lobbiesSnapshotFuture = FirebaseFirestore.instance
        .collection('lobbies')
        .where('venueId', isEqualTo: widget.venueId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
        .where('date', isLessThan: Timestamp.fromDate(dayEnd))
        .get();

    final matchesSnapshotFuture = FirebaseFirestore.instance
        .collection('matches')
        .where('venueId', isEqualTo: widget.venueId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
        .where('date', isLessThan: Timestamp.fromDate(dayEnd))
        .get();

    final snapshots = await Future.wait([lobbiesSnapshotFuture, matchesSnapshotFuture]);

    final bookedHours = <int>{}; // Use a Set for uniqueness

    for (final doc in snapshots[0].docs) { // Lobbies
      final data = doc.data();
      if (data.containsKey('startTime') && data['startTime'] != null) {
        final startTime = data['startTime'] as String;
        final hour = int.tryParse(startTime.split(':')[0]);
        if (hour != null) {
          bookedHours.add(hour);
        }
      }
    }

    for (final doc in snapshots[1].docs) { // Matches
      final data = doc.data() as Map<String, dynamic>;
      if (data.containsKey('startTime') && data['startTime'] != null) {
        final startTime = data['startTime'] as String;
        final hour = int.tryParse(startTime.split(':')[0]);
        if (hour != null) {
          bookedHours.add(hour);
        }
      }
    }

    return bookedHours.toList();
  }

  void _askForTime() {
    _selectTimeSlot();
  }

  Future<void> _selectTimeSlot() async {
    if (_selectedDate == null) {
      // This should not happen if the flow is correct
      return;
    }

    final bookedHours = await _getBookedHours(_selectedDate!);
    final now = DateTime.now();
    int startHour = 0;

    if (_selectedDate!.year == now.year &&
        _selectedDate!.month == now.month &&
        _selectedDate!.day == now.day) {
      startHour = now.hour + 1;
    }

    final selectedHour = await showDialog<int>(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        final colors = theme.extension<AppColors>()!;
        return AlertDialog(
          backgroundColor: colors.cardBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Saat Aralığı Seç', style: TextStyle(color: colors.accent, fontWeight: FontWeight.w700)),
          content: Container(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: 24 - startHour,
              itemBuilder: (BuildContext context, int index) {
                final currentHour = startHour + index;
                final isBooked = bookedHours.contains(currentHour);
                final endHour = (currentHour + 1) % 24;
                final timeSlot =
                    '${currentHour.toString().padLeft(2, '0')}:00 - ${endHour.toString().padLeft(2, '0')}:00';
                return ListTile(
                  title: Text(
                    timeSlot,
                    style: TextStyle(
                      color: isBooked ? colors.secondaryText.withOpacity(0.5) : colors.primaryText,
                      decoration: isBooked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  trailing: isBooked
                      ? Text(
                          'Dolu',
                          style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.bold),
                        )
                      : null,
                  onTap: isBooked
                      ? null
                      : () {
                          Navigator.of(context).pop(currentHour);
                        },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
            ),
          ],
        );
      },
    );

    if (selectedHour != null) {
      final timeSlot = '${selectedHour.toString().padLeft(2, '0')}:00 - ${((selectedHour + 1) % 24).toString().padLeft(2, '0')}:00';
      _selectedTimeSlot = timeSlot;
      _askForLobbyName();
    }
  }

  void _askForLobbyName() {
    setState(() {
      _bookingStage = "ask_lobby_name";
      _messages.add({
        "sender": "bot",
        "text": "Lütfen lobi için bir isim girin:",
      });
    });
  }

  Future<void> _bookMatch(DateTime date, String time, [String? lobbyName]) async {
    setState(() {
      _isThinking = true;
      _messages.add({
        "sender": "bot",
        "text": "",
        "is_thinking": true,
      });
    });

    // Yapay bekleme süresi - 2.5 saniye
    final minimumWaitTime = Future.delayed(const Duration(milliseconds: 2500));

    try {
      final timeParts = time.split(' - ');
      final startTime = timeParts[0];
      final endTime = timeParts[1];

      // Firebase işlemi ve bekleme süresini aynı anda başlat ama ikisinin de bitmesini bekle
      await Future.wait([
        minimumWaitTime,
        (() async {
          // Maç oluştur
          final matchRef = await FirebaseFirestore.instance.collection('matches').add({
            'venueId': widget.venueId,
            'date': Timestamp.fromDate(date),
            'startTime': startTime,
            'endTime': endTime,
            'price': 0,
            'scoreConfirmed': false,
            'scores': {},
            'createdBy': 'admin',
          });

          // Lobi oluştur
          await FirebaseFirestore.instance.collection('lobbies').add({
            'matchId': matchRef.id,
            'venueId': widget.venueId,
            'date': Timestamp.fromDate(date),
            'startTime': startTime,
            'endTime': endTime,
            'players': [],
            'name': lobbyName ?? 'Admin tarafından eklendi',
            'isPrivate': true,
            'createdBy': 'admin',
          });
        })(),
      ]);

      setState(() {
        _messages.removeLast(); // Düşünme animasyonunu kaldır
        _messages.add({
          "sender": "bot",
          "text": "İşlem tamam! ${DateFormat.yMd('tr_TR').format(date)} tarihinde, $time saatine maçınız başarıyla eklendi. İyi eğlenceler!",
        });
        _bookingStage = "idle";
      });
      Navigator.pop(context, true);

    } catch (e) {
      await minimumWaitTime; // Hata olsa bile animasyonu bekle
      setState(() {
        _messages.removeLast();
        _messages.add({
          "sender": "bot",
          "text": "Üzgünüm, bir hata oluştu: $e",
        });
      });
    } finally {
      setState(() {
        _isThinking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final size = MediaQuery.of(context).size;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: size.width * 0.9,
        height: size.height * 0.75, // Ekranın %75'ini kaplasın
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            // HEADER
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colors.accent, colors.accent.withOpacity(0.8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Lottie.asset('assets/images/ai.json', width: 32, height: 32),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SahaAI Asistan',
                        style: TextStyle(
                          color: colors.avatarBg,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'Çevrimiçi',
                        style: TextStyle(
                          color: colors.avatarBg.withOpacity(0.8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close, color: colors.avatarBg),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
            ),

            // MESSAGES
            Expanded(
              child: Container(
                color: colors.secondaryBackground.withOpacity(0.3),
                child: ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    final isBot = message['sender'] == 'bot';
                    final isThinking = message['is_thinking'] == true;

                    if (isThinking) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.cardBackground,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(0),
                              topRight: Radius.circular(20),
                              bottomLeft: Radius.circular(20),
                              bottomRight: Radius.circular(20),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 5,
                                offset: const Offset(0, 2),
                              )
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "İşleminizi gerçekleştiriyorum...",
                                style: TextStyle(color: colors.secondaryText, fontSize: 12),
                              ),
                              const SizedBox(height: 8),
                              Lottie.asset(
                                'assets/images/think.json',
                                width: 200, // Daha büyük animasyon
                                height: 200,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return Column(
                      crossAxisAlignment: isBot ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                      children: [
                        Align(
                          alignment: isBot ? Alignment.centerLeft : Alignment.centerRight,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: size.width * 0.7),
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isBot ? colors.cardBackground : colors.accent,
                              borderRadius: BorderRadius.only(
                                topLeft: isBot ? Radius.zero : const Radius.circular(20),
                                topRight: isBot ? const Radius.circular(20) : Radius.zero,
                                bottomLeft: const Radius.circular(20),
                                bottomRight: const Radius.circular(20),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 5,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            child: Text(
                              message['text'] as String,
                              style: TextStyle(
                                color: isBot ? colors.primaryText : colors.avatarBg,
                                fontSize: 15,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ),
                        // Quick Replies
                        if (message['quick_replies'] != null && index == _messages.length - 1)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: (message['quick_replies'] as List<String>).map((reply) {
                                return ActionChip(
                                  label: Text(reply),
                                  labelStyle: TextStyle(
                                    color: colors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  backgroundColor: colors.accent.withOpacity(0.1),
                                  side: BorderSide(color: colors.accent.withOpacity(0.5)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  onPressed: () => _handleQuickReply(reply),
                                );
                              }).toList(),
                            ),
                          )
                      ],
                    );
                  },
                ),
              ),
            ),

            // INPUT AREA
            if (!_isThinking)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.cardBackground,
                  border: Border(top: BorderSide(color: colors.secondaryBackground)),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        style: TextStyle(color: colors.primaryText),
                        decoration: InputDecoration(
                          hintText: 'Mesajınızı yazın...',
                          hintStyle: TextStyle(color: colors.secondaryText),
                          filled: true,
                          fillColor: colors.secondaryBackground,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (text) {
                          if (text.isNotEmpty) {
                            _handleQuickReply(text);
                            _controller.clear();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: colors.accent.withOpacity(0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: IconButton(
                        onPressed: () {
                          final text = _controller.text;
                          if (text.isNotEmpty) {
                            _handleQuickReply(text);
                            _controller.clear();
                          }
                        },
                        icon: Icon(Icons.send_rounded, color: colors.avatarBg),
                      ),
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
