import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sahadayiz2/theme/app_theme.dart';
import 'package:sahadayiz2/tournament_lobby_screen.dart';

class TournamentManagementScreen extends StatefulWidget {
  final String venueId;
  const TournamentManagementScreen({super.key, required this.venueId});

  @override
  _TournamentManagementScreenState createState() => _TournamentManagementScreenState();
}

class _TournamentManagementScreenState extends State<TournamentManagementScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Scaffold(
      backgroundColor: colors.background,
      body: Column(
        children: [
          _buildTopBar(colors),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('tournaments')
                  .where('venueId', isEqualTo: widget.venueId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: colors.accent,
                      strokeWidth: 3,
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return _buildEmptyState(colors);
                }

                final tournaments = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  if (data['status'] == 'completed') return false;
                  final endDate = (data['endDate'] as Timestamp?)?.toDate();
                  if (endDate != null && endDate.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
                    return false;
                  }
                  return true;
                }).toList();

                if (tournaments.isEmpty) {
                  return _buildEmptyState(colors);
                }

                return _buildTournamentList(tournaments, colors);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _buildCreateButton(colors),
    );
  }

  Widget _buildTopBar(AppColors colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.emoji_events, color: colors.accent, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Turnuva Yönetimi',
                    style: TextStyle(
                      color: colors.primaryText,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Turnuvalarınızı oluşturun ve yönetin',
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
      ),
    );
  }

  Widget _buildEmptyState(AppColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: colors.accent.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.emoji_events_outlined,
                size: 80,
                color: colors.accent.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Henüz Turnuva Yok',
              style: TextStyle(
                color: colors.primaryText,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'İlk turnuvanızı oluşturarak başlayın.\nTakımlar katılmayı bekliyor!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.secondaryText,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _showCreateTournamentDialog(context),
              icon: const Icon(Icons.add_circle_outline, size: 20),
              label: const Text('İlk Turnuvayı Oluştur'),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentList(List<QueryDocumentSnapshot> tournaments, AppColors colors) {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: tournaments.length,
      itemBuilder: (context, index) {
        final tournamentDoc = tournaments[index];
        final tournamentData = tournamentDoc.data() as Map<String, dynamic>;
        final tournamentName = tournamentData['name'] ?? 'İsimsiz Turnuva';
        final teamCount = tournamentData['teamCount'] ?? 0;
        final currentTeams = (tournamentData['teams'] as List?)?.length ?? 0;
        final status = tournamentData['status'] ?? 'waiting_for_teams';
        final startDate = (tournamentData['startDate'] as Timestamp?)?.toDate();
        final endDate = (tournamentData['endDate'] as Timestamp?)?.toDate();

        return _buildTournamentCard(
          tournamentDoc.id,
          tournamentName,
          teamCount,
          currentTeams,
          status,
          startDate,
          endDate,
          colors,
        );
      },
    );
  }

  Widget _buildTournamentCard(
      String tournamentId,
      String name,
      int totalTeams,
      int currentTeams,
      String status,
      DateTime? startDate,
      DateTime? endDate,
      AppColors colors,
      ) {
    final progress = totalTeams > 0 ? currentTeams / totalTeams : 0.0;
    final statusInfo = _getStatusInfo(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.accent.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TournamentLobbyScreen(
                  tournamentId: tournamentId,
                  tournamentName: name,
                  isAdmin: true,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.accent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.emoji_events,
                        color: colors.accent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              color: colors.primaryText,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (startDate != null && endDate != null)
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today,
                                  color: colors.secondaryText,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${startDate.day}.${startDate.month}.${startDate.year} - ${endDate.day}.${endDate.month}.${endDate.year}',
                                  style: TextStyle(
                                    color: colors.secondaryText,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusInfo['color'].withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: statusInfo['color'].withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            statusInfo['icon'],
                            color: statusInfo['color'],
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            statusInfo['text'],
                            style: TextStyle(
                              color: statusInfo['color'],
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          _showDeleteConfirmationDialog(context, tournamentId, name, colors);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatItem(
                        Icons.groups,
                        'Takımlar',
                        '$currentTeams/$totalTeams',
                        colors,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatItem(
                        Icons.percent,
                        'Doluluk',
                        '${(progress * 100).toInt()}%',
                        colors,
                      ),
                    ),
                  ],
                ),
                if (totalTeams > 0) ...[
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Katılım Durumu',
                            style: TextStyle(
                              color: colors.secondaryText,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '$currentTeams / $totalTeams',
                            style: TextStyle(
                              color: colors.primaryText,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: colors.background,
                          color: progress == 1.0 ? Colors.green : colors.accent,
                          minHeight: 8,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value, AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.background.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colors.accent.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.accent, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: colors.secondaryText,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context, String tournamentId, String name, AppColors colors) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: colors.cardBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Turnuvayı Sil',
            style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.bold),
          ),
          content: Text(
            '"$name" turnuvasını silmek istediğinize emin misiniz? Bu işlem geri alınamaz ve tüm eşleşmeler de silinir.',
            style: TextStyle(color: colors.secondaryText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'İptal',
                style: TextStyle(color: colors.secondaryText, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context); // Close dialog

                // Delete tournament document it self
                await FirebaseFirestore.instance.collection('tournaments').doc(tournamentId).delete();
                
                // Delete all matches
                final matchesSnapshot = await FirebaseFirestore.instance
                    .collection('tournaments')
                    .doc(tournamentId)
                    .collection('matches')
                    .get();
                
                final batch = FirebaseFirestore.instance.batch();
                for (var doc in matchesSnapshot.docs) {
                    batch.delete(doc.reference);
                }
                await batch.commit();

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Turnuva başarıyla silindi.'),
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Sil', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Map<String, dynamic> _getStatusInfo(String status) {
    switch (status) {
      case 'waiting_for_teams':
        return {
          'text': 'Bekliyor',
          'icon': Icons.hourglass_empty,
          'color': Colors.orange,
        };
      case 'active':
        return {
          'text': 'Aktif',
          'icon': Icons.play_circle,
          'color': Colors.green,
        };
      case 'completed':
        return {
          'text': 'Tamamlandı',
          'icon': Icons.check_circle,
          'color': Colors.blue,
        };
      default:
        return {
          'text': 'Bilinmiyor',
          'icon': Icons.help,
          'color': Colors.grey,
        };
    }
  }

  Widget _buildCreateButton(AppColors colors) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FloatingActionButton.extended(
        onPressed: () => _showCreateTournamentDialog(context),
        backgroundColor: colors.accent,
        elevation: 0,
        icon: const Icon(Icons.add, size: 24),
        label: const Text(
          'Yeni Turnuva',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _showCreateTournamentDialog(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final teamCountController = TextEditingController();
    final feeController = TextEditingController();
    DateTime? startDate;
    DateTime? endDate;
    DateTime? registrationDate;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              backgroundColor: colors.cardBackground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 500),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colors.accent.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.emoji_events,
                                  color: colors.accent,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Yeni Turnuva',
                                      style: TextStyle(
                                        color: colors.primaryText,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'Turnuva bilgilerini girin',
                                      style: TextStyle(
                                        color: colors.secondaryText,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          _buildDialogTextField(
                            colors,
                            nameController,
                            'Turnuva Adı',
                            'Örn: Kış Kupası 2024',
                            Icons.title,
                            'Lütfen bir turnuva adı girin',
                          ),
                          const SizedBox(height: 16),
                          const SizedBox(height: 16),
                          _buildDialogTextField(
                            colors,
                            teamCountController,
                            'Takım Sayısı',
                            'Örn: 8',
                            Icons.groups,
                            'Lütfen takım sayısını girin',
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 16),
                          _buildDialogTextField(
                            colors,
                            feeController,
                            'Katılım Ücreti (₺)',
                            'Örn: 500',
                            Icons.monetization_on,
                            'Lütfen katılım ücretini girin',
                            keyboardType: TextInputType.numberWithOptions(decimal: true),
                          ),
                          const SizedBox(height: 16),
                          _buildDateSelector(colors, startDate, 'Turnuva Başlangıç Tarihi', (date) {
                            setState(() => startDate = date);
                          }),
                          const SizedBox(height: 16),
                          _buildDateSelector(colors, endDate, 'Turnuva Bitiş Tarihi', (date) {
                            setState(() => endDate = date);
                          }),
                          const SizedBox(height: 16),
                          _buildDateSelector(colors, registrationDate, 'Son Kayıt Tarihi', (date) {
                            setState(() => registrationDate = date);
                          }),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: colors.secondaryText,
                                    side: BorderSide(
                                      color: colors.accent.withOpacity(0.3),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text(
                                    'İptal',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed: () async {
                                    if (formKey.currentState!.validate() && startDate != null && endDate != null && registrationDate != null) {
                                      final venueDoc = await FirebaseFirestore.instance
                                          .collection('venues')
                                          .doc(widget.venueId)
                                          .get();
                                      final venueData = venueDoc.data();
                                      final venueName = venueData?['name'] ?? 'Bilinmeyen Mekan';
                                      final city = venueData?['city'] ?? 'Bilinmeyen Şehir';

                                      await FirebaseFirestore.instance.collection('tournaments').add({
                                        'name': nameController.text,
                                        'venueId': widget.venueId,
                                        'venueName': venueName,
                                        'city': city,
                                        'startDate': startDate,
                                        'endDate': endDate,
                                        'registrationDate': registrationDate,
                                        'teamCount': int.parse(teamCountController.text),
                                        'entryFee': double.tryParse(feeController.text) ?? 0.0,
                                        'teams': [],
                                        'status': 'waiting_for_teams',
                                      });

                                      if (context.mounted) {
                                        Navigator.of(context).pop();
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: const Row(
                                              children: [
                                                Icon(Icons.check_circle, color: Colors.white),
                                                SizedBox(width: 12),
                                                Text('Turnuva başarıyla oluşturuldu!'),
                                              ],
                                            ),
                                            backgroundColor: Colors.green,
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                        );
                                      }
                                    } else if (startDate == null || endDate == null || registrationDate == null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: const Row(
                                            children: [
                                              Icon(Icons.error, color: Colors.white),
                                              SizedBox(width: 12),
                                              Text('Lütfen bir tarih seçin'),
                                            ],
                                          ),
                                          backgroundColor: Colors.orange,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colors.accent,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check, size: 20),
                                      SizedBox(width: 8),
                                      Text(
                                        'Oluştur',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDialogTextField(
      AppColors colors,
      TextEditingController controller,
      String label,
      String hint,
      IconData icon,
      String errorMessage, {
        TextInputType keyboardType = TextInputType.text,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: colors.accent, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: colors.primaryText,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(color: colors.primaryText, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: colors.secondaryText.withOpacity(0.5),
              fontSize: 14,
            ),
            filled: true,
            fillColor: colors.background.withOpacity(0.5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colors.accent.withOpacity(0.1),
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: colors.accent,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.red.withOpacity(0.5),
                width: 1,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Colors.red,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return errorMessage;
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildDateSelector(AppColors colors, DateTime? selectedDate, String label, Function(DateTime) onDateSelected) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.calendar_today, color: colors.accent, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: colors.primaryText,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final DateTime? picked = await showDatePicker(
              context: context,
              initialDate: selectedDate ?? DateTime.now(),
              firstDate: DateTime.now(),
              lastDate: DateTime(2101),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: ColorScheme.light(
                      primary: colors.accent,
                      onPrimary: Colors.white,
                      surface: colors.cardBackground,
                      onSurface: colors.primaryText,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) {
              onDateSelected(picked);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: colors.background.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.accent.withOpacity(0.1),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  selectedDate == null
                      ? 'Tarih seçin'
                      : '${selectedDate.day}.${selectedDate.month}.${selectedDate.year}',
                  style: TextStyle(
                    color: selectedDate == null
                        ? colors.secondaryText.withOpacity(0.5)
                        : colors.primaryText,
                    fontSize: 15,
                  ),
                ),
                Icon(
                  Icons.calendar_month,
                  color: colors.accent,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}