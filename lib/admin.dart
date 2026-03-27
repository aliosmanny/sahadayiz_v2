import 'dart:async'; // Timer/Delay işlemleri için eklendi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:sahadayiz2/admin/calendar_screen.dart';
import 'package:sahadayiz2/admin/chatbot_dialog.dart';
import 'package:sahadayiz2/admin/finance_screen.dart';
import 'package:sahadayiz2/admin/tournament_management_screen.dart';
import 'package:sahadayiz2/admin/venue_info_screen.dart';
import 'package:sahadayiz2/login_screen.dart';
import 'package:sahadayiz2/theme/app_theme.dart';
import 'package:table_calendar/table_calendar.dart';

class AdminScreen extends StatefulWidget {
  final String venueId;

  const AdminScreen({super.key, required this.venueId});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _selectedPageIndex = 0;
  final _formKey = GlobalKey<FormState>();
  bool _loading = true;

  // Controllers for venue details
  late TextEditingController _nameController;
  late TextEditingController _addressController;
  late TextEditingController _phoneController;
  late TextEditingController _workingHoursController;
  late TextEditingController _priceController;

  double _totalRevenue = 0.0;
  double _todayRevenue = 0.0;
  double _thisWeekRevenue = 0.0;
  double _thisMonthRevenue = 0.0;
  List<Map<String, dynamic>> _recentTransactions = [];
  Map<int, double> _dailyRevenue = {};

  // Calendar variables
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Map<String, dynamic>>> _matchesByDay = {};
  List<Map<String, dynamic>> _selectedMatches = [];


  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _addressController = TextEditingController();
    _phoneController = TextEditingController();
    _workingHoursController = TextEditingController();
    _priceController = TextEditingController();

    _fetchVenueData();
    _fetchRevenueHistory();

    _selectedDay = _focusedDay;
    _fetchMatches();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _workingHoursController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _fetchVenueData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('venues')
          .doc(widget.venueId)
          .get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        setState(() {
          _nameController.text = data['name'] ?? '';
          _addressController.text = data['address'] ?? '';
          _phoneController.text = data['phone'] ?? '';
          _workingHoursController.text = data['workingHours'] ?? '';
          _priceController.text = data['price']?.toString() ?? '';
          _totalRevenue = (data['totalRevenue'] ?? 0.0).toDouble();
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _loading = false;
      });
      if (mounted) {
        _showSnackBar('Veri yüklenirken hata oluştu: $e', isError: true);
      }
    }
  }

  Future<void> _fetchRevenueHistory() async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final startOfWeek = today.subtract(Duration(days: now.weekday - 1));
      final startOfMonth = DateTime(now.year, now.month, 1);
      final sevenDaysAgo = today.subtract(const Duration(days: 6));

      final snapshot = await FirebaseFirestore.instance
          .collection('venues')
          .doc(widget.venueId)
          .collection('revenue_history')
          .where('timestamp', isGreaterThanOrEqualTo: sevenDaysAgo)
          .get();

      double todayRevenue = 0;
      double thisWeekRevenue = 0;
      double thisMonthRevenue = 0;
      List<Map<String, dynamic>> recentTransactions = [];
      Map<int, double> dailyRevenue = { for (var i = 0; i < 7; i++) i: 0.0 };

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final amount = (data['amount'] ?? 0).toDouble();
        final timestamp = (data['timestamp'] as Timestamp?)?.toDate();

        if (timestamp != null) {
          if (timestamp.isAfter(today)) {
            todayRevenue += amount;
          }
          if (timestamp.isAfter(startOfWeek)) {
            thisWeekRevenue += amount;
          }
          if (timestamp.isAfter(startOfMonth)) {
            thisMonthRevenue += amount;
          }

          final dayDifference = today.difference(DateTime(timestamp.year, timestamp.month, timestamp.day)).inDays;
          if (dayDifference >= 0 && dayDifference < 7) {
            dailyRevenue[6 - dayDifference] = (dailyRevenue[6 - dayDifference] ?? 0) + amount;
          }
        }
        if (recentTransactions.length < 5) {
          recentTransactions.add({
            'username': data['username'] ?? 'Bilinmiyor',
            'amount': amount,
            'timestamp': timestamp,
          });
        }
      }

      setState(() {
        _todayRevenue = todayRevenue;
        _thisWeekRevenue = thisWeekRevenue;
        _thisMonthRevenue = thisMonthRevenue;
        _recentTransactions = recentTransactions;
        _dailyRevenue = dailyRevenue;
      });
    } catch (e) {
      if (mounted) {
        _showSnackBar('Gelir geçmişi yüklenirken hata oluştu: $e', isError: true);
      }
    }
  }

  Future<void> _fetchMatches() async {
    final lobbySnapshot = await FirebaseFirestore.instance
        .collection('lobbies')
        .where('venueId', isEqualTo: widget.venueId)
        .get();

    final userIds = lobbySnapshot.docs
        .map((doc) {
          final data = doc.data();
          if (data.containsKey('createdBy') && data['createdBy'] is String) {
            return data['createdBy'] as String;
          }
          return null;
        })
        .where((id) => id != null && id.isNotEmpty && id != 'admin')
        .toSet()
        .toList();

    final Map<String, String> userNames = {};
    if (userIds.isNotEmpty) {
      final userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: userIds)
          .get();
      for (final userDoc in userSnapshot.docs) {
        final data = userDoc.data();
        if (data.containsKey('username') && data['username'] is String) {
          userNames[userDoc.id] = data['username'] as String;
        } else {
          userNames[userDoc.id] = 'Bilinmiyor';
        }
      }
    }

    final Map<DateTime, List<Map<String, dynamic>>> matchesByDay = {};
    for (final doc in lobbySnapshot.docs) {
      final data = doc.data();
      final dateValue = data['date'];

      if (dateValue is Timestamp) {
        final date = dateValue.toDate();
        final day = DateTime(date.year, date.month, date.day);

        if (matchesByDay[day] == null) {
          matchesByDay[day] = [];
        }

        final createdBy = data['createdBy'] as String? ?? '';
        final playerName = createdBy == 'admin' ? 'Admin' : userNames[createdBy] ?? 'Bilinmiyor';

        final paidPlayers = List<String>.from(data['paidPlayers'] ?? []);
        final matchType = data['matchType'] as String? ?? '6v6';
        final maxPlayers = (int.tryParse(matchType.split('v')[0]) ?? 6) * 2;
        
        String paymentStatus;
        if (paidPlayers.length >= maxPlayers) {
          paymentStatus = 'Tamamlandı';
        } else if (paidPlayers.length >= 2) {
          paymentStatus = 'Depozito Ödendi';
        } else {
          paymentStatus = 'Bekleniyor';
        }

        final matchData = {
          ...data,
          'id': doc.id,
          'playerName': playerName,
          'paymentStatus': paymentStatus,
        };

        matchesByDay[day]!.add(matchData);
      }
    }

    setState(() {
      _matchesByDay = matchesByDay;
      if (_selectedDay != null) {
        _selectedMatches = _getMatchesForDay(_selectedDay!);
      }
    });
  }

  List<Map<String, dynamic>> _getMatchesForDay(DateTime day) {
    final dayOnly = DateTime(day.year, day.month, day.day);
    return _matchesByDay[dayOnly] ?? [];
  }

  bool isSameDay(DateTime? a, DateTime? b) {
    return a != null && b != null && a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
        _selectedMatches = _getMatchesForDay(selectedDay);
      });
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    if (!mounted) return;
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>();
    final bgColor = colors?.accent ?? Colors.blue;
    final textColor = colors?.avatarBg ?? Colors.white;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? theme.colorScheme.onError : textColor,
          ),
        ),
        backgroundColor: isError ? theme.colorScheme.error : bgColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _logout() async {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.logout, color: colors.accent, size: 28),
            const SizedBox(width: 12),
            Text('Çıkış Yap', style: TextStyle(color: colors.accent, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Text(
          'Admin panelinden çıkış yapmak istediğinizden emin misiniz?',
          style: TextStyle(color: colors.primaryText.withOpacity(0.9), fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('İptal', style: TextStyle(color: colors.secondaryText, fontWeight: FontWeight.w500)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.avatarBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('Çıkış Yap', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
              (Route<dynamic> route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    final pageTitles = ['Finans', 'Halı Saha Bilgileri', 'Takvim', 'Turnuva'];

    return Scaffold(
      appBar: AppBar(
        title: Text(pageTitles[_selectedPageIndex]),
        backgroundColor: colors.background,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0, top: 4.0, bottom: 4.0),
            child: GestureDetector(
              onTap: () async {
                final result = await showDialog<bool>(
                  context: context,
                  barrierColor: Colors.black.withOpacity(0.6),
                  builder: (context) => ChatbotDialog(
                    venueId: widget.venueId,
                    thisMonthRevenue: _thisMonthRevenue,
                    thisWeekRevenue: _thisWeekRevenue,
                  ),
                );
                if (result == true) {
                  _fetchMatches();
                }
              },
              child: Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colors.accent, colors.accent.withOpacity(0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: colors.accent.withOpacity(0.5),
                      blurRadius: 10,
                      spreadRadius: 1,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Lottie.asset(
                    'assets/images/ai.json',
                    width: 40,
                    height: 40,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Çıkış Yap',
          ),
        ],
      ),
      drawer: Drawer(
        child: Container(
          color: colors.secondaryBackground,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: colors.accent,
                ),
                child: Text(
                  'Admin Paneli',
                  style: TextStyle(
                    color: colors.avatarBg,
                    fontSize: 24,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.monetization_on),
                title: const Text('Finans'),
                onTap: () {
                  _onPageSelected(0);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.stadium),
                title: const Text('Halı Saha Bilgileri'),
                onTap: () {
                  _onPageSelected(1);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: const Text('Takvim'),
                onTap: () {
                  _onPageSelected(2);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.emoji_events),
                title: const Text('Turnuva'),
                onTap: () {
                  _onPageSelected(3);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(
                color: colors.accent,
                strokeWidth: 3,
              ),
            )
          : _buildCurrentPage(),
    );
  }

  void _onPageSelected(int index) {
    setState(() {
      _selectedPageIndex = index;
    });
  }

  Widget _buildCurrentPage() {
    switch (_selectedPageIndex) {
      case 0:
        return FinanceScreen(
          todayRevenue: _todayRevenue,
          thisWeekRevenue: _thisWeekRevenue,
          thisMonthRevenue: _thisMonthRevenue,
          recentTransactions: _recentTransactions,
          dailyRevenue: _dailyRevenue,
        );
      case 1:
        return VenueInfoScreen(
          formKey: _formKey,
          nameController: _nameController,
          addressController: _addressController,
          phoneController: _phoneController,
          workingHoursController: _workingHoursController,
          priceController: _priceController,
          onUpdate: _updateVenueData,
        );
      case 2:
        return CalendarScreen(
          focusedDay: _focusedDay,
          selectedDay: _selectedDay,
          matchesByDay: _matchesByDay,
          selectedMatches: _selectedMatches,
          onDaySelected: _onDaySelected,
          getMatchesForDay: _getMatchesForDay,
          onPageChanged: (focusedDay) {
            _focusedDay = focusedDay;
          },
          onDelete: _deleteMatch,
        );
      case 3:
        return TournamentManagementScreen(venueId: widget.venueId);
      default:
        return Container();
    }
  }

  Future<void> _deleteMatch(String lobbyId) async {
    try {
      final lobbyDoc = await FirebaseFirestore.instance.collection('lobbies').doc(lobbyId).get();
      if (lobbyDoc.exists) {
        final matchId = lobbyDoc.data()?['matchId'];
        if (matchId != null) {
          await FirebaseFirestore.instance.collection('matches').doc(matchId).delete();
        }
      }
      await FirebaseFirestore.instance.collection('lobbies').doc(lobbyId).delete();
      _fetchMatches();
      if (mounted) {
        _showSnackBar('Maç başarıyla silindi', isError: false);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Maç silinirken hata: $e', isError: true);
      }
    }
  }

  Future<void> _updateVenueData() async {
    if (_formKey.currentState!.validate()) {
      try {
        await FirebaseFirestore.instance
            .collection('venues')
            .doc(widget.venueId)
            .update({
          'name': _nameController.text,
          'address': _addressController.text,
          'phone': _phoneController.text,
          'workingHours': _workingHoursController.text,
          'price': double.tryParse(_priceController.text) ?? 0,
        });
        if (mounted) {
          _showSnackBar('Bilgiler başarıyla güncellendi', isError: false);
        }
      } catch (e) {
        if (mounted) {
          _showSnackBar('Güncelleme sırasında hata: $e', isError: true);
        }
      }
    }
  }
}
