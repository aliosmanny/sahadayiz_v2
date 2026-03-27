// lib/admin/calendar_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:sahadayiz2/theme/app_theme.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class CalendarScreen extends StatefulWidget {
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final Map<DateTime, List<Map<String, dynamic>>> matchesByDay;
  final List<Map<String, dynamic>> selectedMatches;
  final void Function(DateTime, DateTime) onDaySelected;
  final List<Map<String, dynamic>> Function(DateTime) getMatchesForDay;
  final void Function(DateTime) onPageChanged;

  final Future<void> Function(String)? onDelete;

  const CalendarScreen({
    super.key,
    required this.focusedDay,
    required this.selectedDay,
    required this.matchesByDay,
    required this.selectedMatches,
    required this.onDaySelected,
    required this.getMatchesForDay,
    required this.onPageChanged,
    this.onDelete,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late CalendarFormat _calendarFormat;
  late DateTime _focusedDay;
  String _selectedView = 'calendar'; // calendar, list, stats
  double _calendarZoom = 1.0;
  final double _minZoom = 1.0;
  final double _maxZoom = 2.5;

  @override
  void initState() {
    super.initState();
    _calendarFormat = CalendarFormat.month;
    _focusedDay = widget.focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;

    return Column(
      children: [
        _buildTopBar(colors),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMonthlyStats(colors),
                const SizedBox(height: 20),
                if (_selectedView == 'calendar') ...[
                  _buildCalendar(colors, theme),
                  const SizedBox(height: 20),
                  _buildSelectedDayDetails(colors, theme),
                ] else if (_selectedView == 'list') ...[
                  _buildListView(colors, theme),
                ] else ...[
                  _buildStatsView(colors),
                ],
              ],
            ),
          ),
        ),
      ],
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
      child: Row(
        children: [
          Icon(Icons.calendar_month, color: colors.accent, size: 28),
          const SizedBox(width: 12),
          Text(
            'Maç Takvimi',
            style: TextStyle(
              color: colors.primaryText,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          _buildViewToggle(colors),
        ],
      ),
    );
  }

  Widget _buildViewToggle(AppColors colors) {
    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildViewButton('calendar', Icons.calendar_today, colors),
          _buildViewButton('list', Icons.list_alt, colors),
          _buildViewButton('stats', Icons.bar_chart, colors),
        ],
      ),
    );
  }

  Widget _buildViewButton(String view, IconData icon, AppColors colors) {
    final isSelected = _selectedView == view;
    return GestureDetector(
      onTap: () => setState(() => _selectedView = view),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.white : colors.secondaryText,
          size: 20,
        ),
      ),
    );
  }

  Widget _buildMonthlyStats(AppColors colors) {
    final monthMatches = widget.matchesByDay.entries
        .where((e) => e.key.month == _focusedDay.month && e.key.year == _focusedDay.year)
        .fold<List<Map<String, dynamic>>>(
      [],
          (prev, element) => prev..addAll(element.value),
    );

    final totalMatches = monthMatches.length;
    final totalRevenue = monthMatches.fold<double>(
      0,
          (sum, match) {
        final data = match;
        return sum + (data['price'] ?? 0).toDouble();
      },
    );

    final busyDays = widget.matchesByDay.entries
        .where((e) => e.key.month == _focusedDay.month && e.key.year == _focusedDay.year)
        .length;

    final avgPerDay = busyDays > 0 ? totalMatches / busyDays : 0;

    return Row(
      children: [
        Expanded(child: _buildStatCard(colors, 'Toplam Maç', totalMatches.toString(), Icons.sports_soccer, Colors.blue)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard(colors, 'Gelir', '₺${totalRevenue.toStringAsFixed(0)}', Icons.attach_money, Colors.green)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard(colors, 'Dolu Gün', busyDays.toString(), Icons.event_available, Colors.orange)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard(colors, 'Ort/Gün', avgPerDay.toStringAsFixed(1), Icons.trending_up, Colors.purple)),
      ],
    );
  }

  Widget _buildStatCard(AppColors colors, String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: colors.secondaryText,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ],
      ),
    );
  }

  Widget _buildCalendar(AppColors colors, ThemeData theme) {
    final isZoomed = _calendarZoom > 1.5;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy', 'tr_TR').format(_focusedDay),
                  style: TextStyle(
                    color: colors.primaryText,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left, color: colors.primaryText),
                    onPressed: () {
                      setState(() {
                        _focusedDay = DateTime(_focusedDay.year, _focusedDay.month - 1);
                      });
                      widget.onPageChanged(_focusedDay);
                    },
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(),
                  ),
                  IconButton(
                    icon: Icon(Icons.today, color: colors.accent, size: 20),
                    onPressed: () {
                      setState(() {
                        _focusedDay = DateTime.now();
                      });
                      widget.onPageChanged(_focusedDay);
                    },
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right, color: colors.primaryText),
                    onPressed: () {
                      setState(() {
                        _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + 1);
                      });
                      widget.onPageChanged(_focusedDay);
                    },
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.zoom_in, size: 16, color: colors.secondaryText),
              const SizedBox(width: 8),
              Text(
                'Zoom: ${(_calendarZoom * 100).toInt()}%',
                style: TextStyle(
                  color: colors.secondaryText,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => setState(() => _calendarZoom = 1.0),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colors.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(Icons.refresh, size: 16, color: colors.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onScaleStart: (_) {},
            onScaleUpdate: (details) {
              setState(() {
                _calendarZoom = (_calendarZoom * details.scale).clamp(_minZoom, _maxZoom);
              });
            },
            child: Transform.scale(
              scale: _calendarZoom,
              child: TableCalendar(
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                selectedDayPredicate: (day) => isSameDay(widget.selectedDay, day),
                onDaySelected: widget.onDaySelected,
                calendarBuilders: CalendarBuilders(
                  defaultBuilder: (context, day, focusedDay) {
                    return _buildDayCell(day, false, false, colors);
                  },
                  selectedBuilder: (context, day, focusedDay) {
                    return _buildDayCell(day, true, false, colors);
                  },
                  todayBuilder: (context, day, focusedDay) {
                    return _buildDayCell(day, false, true, colors);
                  },
                  markerBuilder: (context, date, events) {
                    // Siyah noktaları tamamen devre dışı bırak
                    return const SizedBox.shrink();
                  },
                ),
                calendarStyle: CalendarStyle(
                  cellMargin: EdgeInsets.all(4 / _calendarZoom),
                  defaultTextStyle: TextStyle(color: colors.primaryText),
                  weekendTextStyle: TextStyle(color: colors.accent),
                  outsideTextStyle: TextStyle(color: colors.secondaryText.withOpacity(0.5)),
                ),
                daysOfWeekStyle: DaysOfWeekStyle(
                  weekdayStyle: TextStyle(color: colors.secondaryText, fontWeight: FontWeight.w600),
                  weekendStyle: TextStyle(color: colors.accent, fontWeight: FontWeight.w600),
                ),
                headerVisible: false,
                onFormatChanged: (format) {
                  if (_calendarFormat != format) {
                    setState(() => _calendarFormat = format);
                  }
                },
                onPageChanged: (focusedDay) {
                  setState(() => _focusedDay = focusedDay);
                  widget.onPageChanged(focusedDay);
                },
              ),
            ),
          ),
          // iPhone tarzı zoom modunda maç listesi
          if (isZoomed && widget.selectedDay != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.background.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.accent.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: _buildZoomedDayMatches(colors),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildZoomedDayMatches(AppColors colors) {
    if (widget.selectedMatches.isEmpty) {
      return Row(
        children: [
          Icon(Icons.event_busy, size: 16, color: colors.secondaryText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Bu günde maç yok',
              style: TextStyle(
                color: colors.secondaryText,
                fontSize: 13,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.event, size: 16, color: colors.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                DateFormat('d MMMM, EEEE', 'tr_TR').format(widget.selectedDay!),
                style: TextStyle(
                  color: colors.primaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: colors.accent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${widget.selectedMatches.length}',
                style: TextStyle(
                  color: colors.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...widget.selectedMatches.take(3).map((match) {
          final data = match;
          final startTime = data['startTime']?.toString() ?? '--:--';
          final endTime = data['endTime']?.toString() ?? '--:--';
          final status = data['status'] ?? 'pending';

          Color statusColor = status == 'confirmed'
              ? Colors.green
              : status == 'cancelled'
              ? Colors.red
              : Colors.orange;

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: statusColor.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 30,
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$startTime - $endTime',
                        style: TextStyle(
                          color: colors.primaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (data['playerName'] != null)
                        Text(
                          data['playerName'].toString(),
                          style: TextStyle(
                            color: colors.secondaryText,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (data['price'] != null)
                  Text(
                    '₺${data['price']}',
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          );
        }),
        if (widget.selectedMatches.length > 3)
          Center(
            child: Text(
              '+${widget.selectedMatches.length - 3} maç daha',
              style: TextStyle(
                color: colors.secondaryText,
                fontSize: 11,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDayCell(DateTime day, bool isSelected, bool isToday, AppColors colors) {
    final matches = widget.getMatchesForDay(day);

    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: isSelected
            ? colors.accent
            : isToday
            ? colors.accent.withOpacity(0.3)
            : matches.isEmpty
            ? colors.background.withOpacity(0.5)
            : colors.accent.withOpacity(0.1),
        shape: BoxShape.circle,
        border: isToday && !isSelected
            ? Border.all(color: colors.accent, width: 2)
            : null,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              day.day.toString(),
              style: TextStyle(
                color: isSelected ? Colors.white : colors.primaryText,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            if (matches.isNotEmpty)
              const SizedBox(height: 2),
            if (matches.isNotEmpty)
              Text(
                '${matches.length} maç',
                style: TextStyle(
                  color: isSelected ? Colors.white.withOpacity(0.9) : colors.accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedDayDetails(AppColors colors, ThemeData theme) {
    if (widget.selectedDay == null) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: colors.cardBackground.withOpacity(0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.accent.withOpacity(0.2)),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.calendar_today, size: 48, color: colors.secondaryText.withOpacity(0.5)),
              const SizedBox(height: 16),
              Text(
                'Bir tarih seçin',
                style: TextStyle(color: colors.secondaryText, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    if (widget.selectedMatches.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.event_busy, size: 48, color: colors.secondaryText.withOpacity(0.5)),
              const SizedBox(height: 16),
              Text(
                'Bu tarihte maç bulunmuyor',
                style: TextStyle(color: colors.secondaryText, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                DateFormat('d MMMM yyyy', 'tr_TR').format(widget.selectedDay!),
                style: TextStyle(color: colors.primaryText, fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      );
    }

    final dayRevenue = widget.selectedMatches.fold<double>(
      0,
          (sum, match) {
        final data = match;
        return sum + (data['price'] ?? 0).toDouble();
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colors.accent.withOpacity(0.2), colors.accent.withOpacity(0.05)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(widget.selectedDay!),
                      style: TextStyle(
                        color: colors.primaryText,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${widget.selectedMatches.length} maç • ₺${dayRevenue.toStringAsFixed(0)} gelir',
                      style: TextStyle(color: colors.secondaryText, fontSize: 14),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.accent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.sports_soccer, color: colors.accent, size: 28),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.selectedMatches.length,
          itemBuilder: (context, index) {
            final match = widget.selectedMatches[index];
            final data = match;
            return _buildMatchCard(data, colors, index);
          },
        ),
      ],
    );
  }

  Widget _buildMatchCard(Map<String, dynamic> data, AppColors colors, int index) {
    final startTime = data['startTime']?.toString() ?? '--:--';
    final endTime = data['endTime']?.toString() ?? '--:--';
    final price = (data['price'] ?? 0).toDouble();
    final paymentStatus = data['paymentStatus'] ?? 'Bekleniyor';
    final playerName = data['playerName'] ?? 'Bilinmiyor';

    Color statusColor;
    IconData statusIcon;
    String statusText;

    switch (paymentStatus) {
      case 'Tamamlandı':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = 'Tamamlandı';
        break;
      case 'Depozito Ödendi':
        statusColor = Colors.blue;
        statusIcon = Icons.check_circle_outline;
        statusText = 'Depozito Ödendi';
        break;
      default:
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
        statusText = 'Bekleniyor';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.accent.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: colors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  '#${index + 1}',
                  style: TextStyle(
                    color: colors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 16, color: colors.secondaryText),
                      const SizedBox(width: 4),
                      Text(
                        '$startTime - $endTime',
                        style: TextStyle(
                          color: colors.primaryText,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.person, size: 14, color: colors.secondaryText),
                      const SizedBox(width: 4),
                      Text(
                        playerName,
                        style: TextStyle(color: colors.secondaryText, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '₺${price.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            if (paymentStatus == 'Bekleniyor' && widget.onDelete != null)
              IconButton(
                icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
                onPressed: () => _showDeleteConfirmationDialog(data['id']),
              ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmationDialog(String lobbyId) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColors>()!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.cardBackground,
        title: Text('Maçı Sil', style: TextStyle(color: colors.primaryText)),
        content: Text('Bu maçı silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.', style: TextStyle(color: colors.secondaryText)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('İptal', style: TextStyle(color: colors.secondaryText)),
          ),
          TextButton(
            onPressed: () {
              widget.onDelete!(lobbyId);
              Navigator.pop(context);
            },
            child: Text('Sil', style: TextStyle(color: theme.colorScheme.error)),
          ),
        ],
      ),
    );
  }

  Widget _buildListView(AppColors colors, ThemeData theme) {
    final allMatches = widget.matchesByDay.entries
        .where((e) => e.key.month == _focusedDay.month && e.key.year == _focusedDay.year)
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    if (allMatches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(Icons.event_busy, size: 64, color: colors.secondaryText.withOpacity(0.5)),
              const SizedBox(height: 16),
              Text(
                'Bu ayda maç bulunmuyor',
                style: TextStyle(color: colors.secondaryText, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: allMatches.length,
      itemBuilder: (context, index) {
        final entry = allMatches[index];
        final date = entry.key;
        final matches = entry.value;

        return _buildDaySection(date, matches, colors);
      },
    );
  }

  Widget _buildDaySection(DateTime date, List<Map<String, dynamic>> matches, AppColors colors) {
    final dayRevenue = matches.fold<double>(
      0,
          (sum, match) {
        final data = match;
        return sum + (data['price'] ?? 0).toDouble();
      },
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.accent.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(date),
                        style: TextStyle(
                          color: colors.primaryText,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${matches.length} maç • ₺${dayRevenue.toStringAsFixed(0)}',
                        style: TextStyle(color: colors.secondaryText, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ...matches.asMap().entries.map((e) {
            final data = e.value;
            return _buildMatchCard(data, colors, e.key);
          }),
        ],
      ),
    );
  }

  Widget _buildStatsView(AppColors colors) {
    final monthMatches = widget.matchesByDay.entries
        .where((e) => e.key.month == _focusedDay.month && e.key.year == _focusedDay.year)
        .fold<List<Map<String, dynamic>>>(
      [],
          (prev, element) => prev..addAll(element.value),
    );

    final statusCounts = <String, int>{};
    final hourlyDistribution = <int, int>{};

    for (var match in monthMatches) {
      final data = match;
      final status = data['status'] ?? 'pending';
      statusCounts[status] = (statusCounts[status] ?? 0) + 1;

      final startTime = data['startTime']?.toString() ?? '';
      if (startTime.isNotEmpty) {
        final hour = int.tryParse(startTime.split(':')[0]) ?? 0;
        hourlyDistribution[hour] = (hourlyDistribution[hour] ?? 0) + 1;
      }
    }

    return Column(
      children: [
        _buildStatsCard(
          colors,
          'Durum Dağılımı',
          Icons.pie_chart,
          _buildStatusChart(statusCounts, colors),
        ),
        const SizedBox(height: 20),
        _buildStatsCard(
          colors,
          'Saatlik Dağılım',
          Icons.schedule,
          _buildHourlyChart(hourlyDistribution, colors),
        ),
      ],
    );
  }

  Widget _buildStatsCard(AppColors colors, String title, IconData icon, Widget child) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.accent, size: 24),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  color: colors.primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildStatusChart(Map<String, int> statusCounts, AppColors colors) {
    final total = statusCounts.values.fold(0, (a, b) => a + b);
    if (total == 0) {
      return Center(
        child: Text('Veri yok', style: TextStyle(color: colors.secondaryText)),
      );
    }

    return Column(
      children: statusCounts.entries.map((entry) {
        final percentage = (entry.value / total * 100);
        Color barColor;
        String label;

        switch (entry.key) {
          case 'confirmed':
            barColor = Colors.green;
            label = 'Onaylı';
            break;
          case 'cancelled':
            barColor = Colors.red;
            label = 'İptal';
            break;
          default:
            barColor = Colors.orange;
            label = 'Beklemede';
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label, style: TextStyle(color: colors.primaryText, fontWeight: FontWeight.w600)),
                  Text('${entry.value} (${percentage.toStringAsFixed(1)}%)',
                      style: TextStyle(color: colors.secondaryText)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor: colors.background,
                  color: barColor,
                  minHeight: 8,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHourlyChart(Map<int, int> hourlyDistribution, AppColors colors) {
    if (hourlyDistribution.isEmpty) {
      return Center(
        child: Text('Veri yok', style: TextStyle(color: colors.secondaryText)),
      );
    }

    final maxCount = hourlyDistribution.values.reduce((a, b) => a > b ? a : b);
    final sortedHours = hourlyDistribution.keys.toList()..sort();

    return SizedBox(
      height: 200,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: sortedHours.map((hour) {
          final count = hourlyDistribution[hour]!;
          final heightFactor = count / maxCount;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    count.toString(),
                    style: TextStyle(
                      color: colors.secondaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 150 * heightFactor,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.accent, colors.accent.withOpacity(0.6)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$hour:00',
                    style: TextStyle(
                      color: colors.secondaryText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  bool isSameDay(DateTime? a, DateTime? b) {
    return a != null && b != null && a.year == b.year && a.month == b.month && a.day == b.day;
  }
}