import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/calendar/repositories/calendar_repository.dart';
import 'package:roomease/features/calendar/models/calendar_event.dart';

/// ViewModel tổng hợp sự kiện lịch (thu tiền & bảo trì) và nhóm theo ngày.
class CalendarViewModel extends ChangeNotifier {
  final CalendarRepository _repository;

  String? _uid;
  String? _ownerId;

  List<CalendarEvent> _rentEvents = [];
  List<CalendarEvent> _maintenanceEvents = [];

  StreamSubscription<List<CalendarEvent>>? _rentSub;
  StreamSubscription<List<CalendarEvent>>? _maintenanceSub;

  bool _isLoading = true;
  bool _isDisposed = false;
  String? _error;

  CalendarViewModel({CalendarRepository? repository})
    : _repository = repository ?? CalendarRepository();

  bool get isLoading => _isLoading;
  String? get error => _error;

  List<CalendarEvent> get rentEvents => List.unmodifiable(_rentEvents);
  List<CalendarEvent> get maintenanceEvents =>
      List.unmodifiable(_maintenanceEvents);

  /// Tất cả sự kiện, sắp xếp theo ngày.
  List<CalendarEvent> get allEvents {
    final list = [..._rentEvents, ..._maintenanceEvents];
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  /// Sự kiện nhóm theo ngày (chỉ lấy ngày, bỏ giờ).
  Map<DateTime, List<CalendarEvent>> get eventsByDay {
    final map = <DateTime, List<CalendarEvent>>{};
    for (final e in allEvents) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      map.putIfAbsent(day, () => []).add(e);
    }
    return map;
  }

  /// Các ngày trong tháng có sự kiện (dùng đánh dấu trên calendar).
  Set<int> daysWithEvents(int year, int month) {
    final days = <int>{};
    for (final e in allEvents) {
      if (e.date.year == year && e.date.month == month) {
        days.add(e.date.day);
      }
    }
    return days;
  }

  /// Sự kiện của một ngày cụ thể.
  List<CalendarEvent> eventsOnDay(int year, int month, int day) {
    final target = DateTime(year, month, day);
    return allEvents.where((e) {
      final d = DateTime(e.date.year, e.date.month, e.date.day);
      return d == target;
    }).toList();
  }

  void start({
    required String uid,
    String? ownerId,
  }) {
    _uid = uid;
    _ownerId = ownerId;
    _load();
  }

  void _load() {
    _isLoading = true;
    _error = null;
    _rentSub?.cancel();
    _maintenanceSub?.cancel();
    _notifySafely();

    final isOwnerMode = _ownerId != null && _ownerId!.isNotEmpty;

    if (isOwnerMode) {
      _rentSub = _repository.watchRentEventsForOwner(_ownerId!).listen(
        (events) {
          _rentEvents = events;
          _isLoading = false;
          _notifySafely();
        },
        onError: (e) {
          _error = AppErrorMessage.format(e);
          _isLoading = false;
          _notifySafely();
        },
      );

      _maintenanceSub = _repository
          .watchMaintenanceEvents(_ownerId!)
          .listen(
            (events) {
              _maintenanceEvents = events;
              _isLoading = false;
              _notifySafely();
            },
            onError: (e) {
              _error = AppErrorMessage.format(e);
              _isLoading = false;
              _notifySafely();
            },
          );
    } else if (_uid != null && _uid!.isNotEmpty) {
      _maintenanceEvents = [];
      _rentSub = _repository.watchRentEvents(_uid!).listen(
        (events) {
          _rentEvents = events;
          _isLoading = false;
          _notifySafely();
        },
        onError: (e) {
          _error = AppErrorMessage.format(e);
          _isLoading = false;
          _notifySafely();
        },
      );
    } else {
      _isLoading = false;
      _notifySafely();
    }
  }

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  Future<void> refresh() {
    _load();
    return Future.value();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _rentSub?.cancel();
    _maintenanceSub?.cancel();
    super.dispose();
  }
}
