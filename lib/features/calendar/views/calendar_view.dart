import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/features/calendar/models/calendar_event.dart';
import 'package:roomease/features/calendar/viewmodels/calendar_view_model.dart';

class CalendarView extends StatefulWidget {
  final String currentLanguage;
  final String uid;
  final String? ownerId;

  const CalendarView({
    super.key,
    required this.currentLanguage,
    required this.uid,
    this.ownerId,
  });

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  late final CalendarViewModel _viewModel;

  DateTime _focusedMonth = DateTime.now();

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = CalendarViewModel();
    _viewModel.start(uid: widget.uid, ownerId: widget.ownerId);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _prevMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
    });
  }

  String _formatCurrency(int? amount) {
    if (amount == null) return '';
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
  }

  String _eventTitle(CalendarEvent e) {
    return e.isMaintenance
        ? (_isVi ? 'Bảo trì phòng' : 'Room maintenance')
        : (_isVi ? 'Thu tiền phòng' : 'Rent payment due');
  }

  Color _eventColor(CalendarEvent e) {
    return e.isMaintenance ? AppColors.overdue : AppColors.available;
  }

  @override
  Widget build(BuildContext context) {
    final year = _focusedMonth.year;
    final month = _focusedMonth.month;

    final monthName = _isVi ? _viMonthName(month) : _enMonthName(month);

    final firstDay = DateTime(year, month, 1);
    // Thứ trong tuần: DateTime.monday = 1 ... sunday = 7. Chỉ số cột 0=Thứ2 ... 6=CN.
    final int firstWeekday = firstDay.weekday; // 1..7
    final int firstCol = firstWeekday - 1; // 0..6
    final daysInMonth = DateTime(year, month + 1, 0).day;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isVi ? 'Lịch thu tiền & Bảo trì' : 'Rent & Maintenance Calendar',
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => _viewModel.refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _viewModel,
        builder: (context, _) {
          if (_viewModel.isLoading && _viewModel.allEvents.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_viewModel.error != null && _viewModel.allEvents.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _isVi
                          ? 'Không thể tải dữ liệu lịch.'
                          : 'Could not load calendar events.',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _viewModel.refresh(),
                      icon: const Icon(Icons.refresh),
                      label: Text(_isVi ? 'Thử lại' : 'Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final daysWithEvents = _viewModel.daysWithEvents(year, month);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: _prevMonth,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      '$monthName $year',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      onPressed: _nextMonth,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Lịch grid.
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      Row(
                        children: List.generate(7, (i) {
                          final labels = _isVi
                              ? ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']
                              : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                          return Expanded(
                            child: Text(
                              labels[i],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                childAspectRatio: 1,
                              ),
                          itemCount: firstCol + daysInMonth,
                          itemBuilder: (context, index) {
                            if (index < firstCol) {
                              return const SizedBox();
                            }
                            final day = index - firstCol + 1;
                            final date = DateTime(year, month, day);
                            final hasEvent = daysWithEvents.contains(day);
                            final events = _viewModel.eventsOnDay(
                              year,
                              month,
                              day,
                            );
                            final today = DateTime.now();
                            final isToday =
                                date.year == today.year &&
                                date.month == today.month &&
                                date.day == today.day;

                            return GestureDetector(
                              onTap: () => _showDayEvents(context, day, events),
                              child: Container(
                                margin: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: isToday
                                      ? AppColors.primary.withValues(alpha: 0.1)
                                      : null,
                                  border: hasEvent
                                      ? Border.all(
                                          color: AppColors.primary,
                                          width: 1.5,
                                        )
                                      : null,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$day',
                                      style: TextStyle(
                                        fontWeight: isToday
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isToday
                                            ? AppColors.primary
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    if (hasEvent) ...[
                                      const SizedBox(height: 3),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          ...events.take(3).map(
                                                (e) => Container(
                                                  width: 6,
                                                  height: 6,
                                                  margin:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 1,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: _eventColor(e),
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ),
                                          if (events.length > 3)
                                            Container(
                                              width: 6,
                                              height: 6,
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 1,
                                                  ),
                                              decoration: const BoxDecoration(
                                                color: AppColors.textSecondary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Danh sách sự kiện của tháng.
              Expanded(
                flex: 3,
                child: _buildEventList(year, month),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEventList(int year, int month) {
    final eventsByDay = _viewModel.eventsByDay;
    final monthEvents = <CalendarEvent>[];
    for (final entry in eventsByDay.entries) {
      if (entry.key.year == year && entry.key.month == month) {
        monthEvents.addAll(entry.value);
      }
    }

    monthEvents.sort((a, b) => a.date.compareTo(b.date));

    if (monthEvents.isEmpty) {
      return Center(
        child: Text(
          _isVi
              ? 'Không có sự kiện nào trong tháng này.'
              : 'No events this month.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: monthEvents.length,
      itemBuilder: (context, index) {
        final e = monthEvents[index];
        final dayEvents = _viewModel.eventsOnDay(
          e.date.year,
          e.date.month,
          e.date.day,
        );
        final isFirst = dayEvents.first == e;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isFirst)
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 6),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _eventColor(e),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatDay(e.date),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: _eventColor(e).withValues(alpha: 0.1),
                child: Icon(
                  e.isMaintenance ? Icons.build_outlined : Icons.attach_money,
                  color: _eventColor(e),
                  size: 18,
                ),
              ),
              title: Text(
                _eventTitle(e),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  if (e.propertyName != null && e.propertyName!.isNotEmpty)
                    Text(
                      _isVi
                          ? 'Nhà trọ: ${e.propertyName}'
                          : 'Property: ${e.propertyName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  if (e.roomName != null && e.roomName!.isNotEmpty)
                    Text(
                      _isVi
                          ? 'Phòng: ${e.roomName}'
                          : 'Room: ${e.roomName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  if (e.isRent && e.amount != null)
                    Text(
                      _isVi
                          ? 'Số tiền: ${_formatCurrency(e.amount)} đ'
                          : 'Amount: ${_formatCurrency(e.amount)} đ',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
              trailing: const Icon(Icons.chevron_right, size: 18),
            ),
            if (isFirst && index < monthEvents.length - 1)
              const Divider(height: 1),
          ],
        );
      },
    );
  }

  String _formatDay(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String _viMonthName(int m) {
    const names = [
      '',
      'Tháng 1',
      'Tháng 2',
      'Tháng 3',
      'Tháng 4',
      'Tháng 5',
      'Tháng 6',
      'Tháng 7',
      'Tháng 8',
      'Tháng 9',
      'Tháng 10',
      'Tháng 11',
      'Tháng 12',
    ];
    return names[m];
  }

  String _enMonthName(int m) {
    const names = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return names[m];
  }

  void _showDayEvents(
    BuildContext context,
    int day,
    List<CalendarEvent> events,
  ) {
    if (events.isEmpty) return;
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isVi ? 'Sự kiện ngày $day' : 'Events on day $day',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ...events.map((e) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    e.isMaintenance ? Icons.build_outlined : Icons.attach_money,
                    color: _eventColor(e),
                  ),
                  title: Text(_eventTitle(e)),
                  subtitle: Text(
                    '${e.propertyName ?? ''}'
                    '${e.roomName != null ? ' • ${e.roomName}' : ''}',
                  ),
                  trailing: e.isRent && e.amount != null
                      ? Text(
                          '${_formatCurrency(e.amount)} đ',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        )
                      : null,
                )),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(_isVi ? 'Đóng' : 'Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
