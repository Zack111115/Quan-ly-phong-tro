import 'package:flutter/foundation.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/admin/dashboard/models/admin_dashboard_model.dart';
import 'package:roomease/features/admin/dashboard/repositories/admin_dashboard_repository.dart';

class AdminDashboardViewModel extends ChangeNotifier {
  final AdminDashboardRepository _repository;

  AdminDashboardModel? dashboard;

  bool isLoading = false;
  String? errorMessage;

  bool _isDisposed = false;

  AdminDashboardViewModel({
    AdminDashboardRepository? repository,
    bool autoLoad = true,
  }) : _repository = repository ?? AdminDashboardRepository() {
    if (autoLoad) {
      loadDashboard();
    }
  }

  Future<void> loadDashboard() async {
    if (_isDisposed) return;

    isLoading = true;
    errorMessage = null;
    _notifySafely();

    try {
      dashboard = await _repository.getDashboardData();
    } catch (e) {
      errorMessage = AppErrorMessage.format(e);
    }

    isLoading = false;
    _notifySafely();
  }

  Future<void> refresh() async {
    await loadDashboard();
  }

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
