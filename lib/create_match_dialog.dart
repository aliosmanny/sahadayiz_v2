import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:sahadayiz2/lobby.dart';
import 'package:sahadayiz2/theme/app_theme.dart';

class CreateMatchDialog extends StatefulWidget {
  final String venueId;

  const CreateMatchDialog({super.key, required this.venueId});

  @override
  _CreateMatchDialogState createState() => _CreateMatchDialogState();
}

class _CreateMatchDialogState extends State<CreateMatchDialog> {
  late TextEditingController _lobbyNameController;
  DateTime? _selectedDate;
  int? _selectedHour;
  bool _isPublic = true;
  final List<String> _selectedPositions = [];

  @override
  void initState() {
    super.initState();
    _lobbyNameController = TextEditingController();
  }

  @override
  void dispose() {
    _lobbyNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return AlertDialog(
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.add, color: colors.accent, size: 28),
          const SizedBox(width: 12),
          Text('Maç Oluştur', style: TextStyle(color: colors.accent, fontWeight: FontWeight.w700)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _lobbyNameController,
            decoration: InputDecoration(
              labelText: 'Lobi Adı',
              labelStyle: TextStyle(color: colors.accent),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.accent),
              ),
            ),
            style: TextStyle(color: colors.primaryText),
          ),
          ListTile(
            leading: Icon(Icons.calendar_today, color: colors.accent),
            title: Text(
              _selectedDate == null ? 'Tarih Seç' : DateFormat.yMd('tr_TR').format(_selectedDate!),
              style: TextStyle(color: colors.primaryText),
            ),
            onTap: () => _selectDate(context),
          ),
          ListTile(
            leading: Icon(Icons.access_time, color: colors.accent),
            title: Text(
              _selectedHour == null
                  ? 'Saat Aralığı Seç'
                  : '${_selectedHour.toString().padLeft(2, '0')}:00 - ${((_selectedHour! + 1) % 24).toString().padLeft(2, '0')}:00',
              style: TextStyle(color: colors.primaryText),
            ),
            onTap: () => _selectTimeSlot(context),
          ),
          SwitchListTile(
            title: Text('Herkese Açık', style: TextStyle(color: colors.primaryText)),
            value: _isPublic,
            onChanged: (bool value) {
              setState(() {
                _isPublic = value;
              });
            },
            activeColor: colors.accent,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Aranan Mevki (Opsiyonel)', style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8.0,
                  children: ['Forvet', 'Orta Saha', 'Defans', 'Kaleci'].map((pos) {
                    final isSelected = _selectedPositions.contains(pos);
                    return ChoiceChip(
                      label: Text(pos),
                      selected: isSelected,
                      selectedColor: colors.accent.withOpacity(0.2),
                      backgroundColor: colors.background,
                      labelStyle: TextStyle(color: isSelected ? colors.accent : colors.secondaryText),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedPositions.add(pos);
                          } else {
                            _selectedPositions.remove(pos);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
        ),
        ElevatedButton(
          onPressed: _createMatch,
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: colors.avatarBg,
          ),
          child: const Text('Oluştur'),
        ),
      ],
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _selectedHour = null; // Tarih değiştiğinde saati sıfırla
      });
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

  Future<void> _selectTimeSlot(BuildContext context) async {
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen önce bir tarih seçin.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final now = DateTime.now();
    final bookedHours = await _getBookedHours(_selectedDate!);
    int startHour = 0;

    if (_selectedDate!.year == now.year &&
        _selectedDate!.month == now.month &&
        _selectedDate!.day == now.day) {
      startHour = now.hour + 1;
    }

    final selectedHour = await showDialog<int>(
      context: context,
      builder: (BuildContext context) {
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
      setState(() {
        _selectedHour = selectedHour;
      });
    }
  }

  void _createMatch() async {
    if (_selectedDate == null || _selectedHour == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen tarih ve saat aralığı seçin.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final selectedDateTime = DateTime(
        _selectedDate!.year, _selectedDate!.month, _selectedDate!.day, _selectedHour!);

    if (selectedDateTime.isBefore(now)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Geçmiş bir tarihe veya saate maç oluşturulamaz.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maç oluşturmak için giriş yapmalısınız.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      // Son bir kez daha o saat diliminin dolu olup olmadığını kontrol et
      final bookedHours = await _getBookedHours(_selectedDate!);
      if (bookedHours.contains(_selectedHour!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bu saat dilimi az önce doldu. Lütfen başka bir saat seçin.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final matchDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedHour!,
        0,
      );

      final startTimeString = '${_selectedHour!.toString().padLeft(2, '0')}:00';
      final endHour = ((_selectedHour! + 1) % 24);
      final endTimeString = '${endHour.toString().padLeft(2, '0')}:00';

      // Create match document
      final matchRef = await FirebaseFirestore.instance.collection('matches').add({
        'venueId': widget.venueId,
        'date': Timestamp.fromDate(matchDateTime),
        'startTime': startTimeString,
        'endTime': endTimeString,
        'createdBy': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Create lobby document
      final lobbyRef = await FirebaseFirestore.instance.collection('lobbies').add({
        'name': _lobbyNameController.text.isNotEmpty ? _lobbyNameController.text : 'Maç Lobisi',
        'venueId': widget.venueId,
        'matchId': matchRef.id,
        'date': Timestamp.fromDate(matchDateTime),
        'startTime': startTimeString,
        'endTime': endTimeString,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': user.uid,
        'matchType': '6v6',
        'teamA': [],
        'teamB': [],
        'isPublic': _isPublic,
        'players': [user.uid],
        'neededPositions': _selectedPositions,
      });

      // Update match with lobbyId
      await matchRef.update({'lobbyId': lobbyRef.id});

      Navigator.pop(context); // Close the dialog
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => LobbyScreen(lobbyId: lobbyRef.id),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Maç oluşturulurken bir hata oluştu: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
