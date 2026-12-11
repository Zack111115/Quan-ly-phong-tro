import 'package:flutter/foundation.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/admin/operations/models/admin_system_statistics.dart';
import 'package:roomease/features/admin/operations/repositories/admin_operations_repository.dart';

/// ViewModel quản lý số liệu thống kê doanh thu, công nợ và công suất toàn hệ thống.
class AdminStatisticsViewModel extends ChangeNotifier {
  final AdminOperationsRepository _repository;

  AdminSystemStatistics? statistics;
  bool isLoading = false;
  String? errorMessage;
  bool _isDisposed = false;

  AdminStatisticsViewModel({
    AdminOperationsRepository? repository,
    bool autoLoad = true,
  }) : _repository = repository ?? AdminOperationsRepository() {
    if (autoLoad) {
      load();
    }
  }

  Future<void> load() async {
    if (_isDisposed) return;

    isLoading = true;
    errorMessage = null;
    _notifySafely();

    try {
      statistics = await _repository.getSystemStatistics();
    } catch (error) {
      errorMessage = AppErrorMessage.format(error);
    }

    isLoading = false;
    _notifySafely();
  }

  Future<void> refresh() => load();

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
