import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/tenant/dashboard/models/tenant_dashboard_model.dart';
import 'package:roomease/features/tenant/dashboard/repositories/tenant_dashboard_repository.dart';

class TenantDashboardViewModel extends ChangeNotifier {
  final TenantDashboardRepository _repository;

  TenantDashboardViewModel({TenantDashboardRepository? repository})
    : _repository = repository ?? TenantDashboardRepository();

  TenantDashboardModel? dashboard;

  bool isLoading = true;
  bool _isDisposed = false;
  String? errorMessage;

  StreamSubscription<TenantDashboardModel>? _subscription;

  void start() {
    loadDashboard();
  }

  void loadDashboard() {
    _subscription?.cancel();

    isLoading = dashboard == null;
    errorMessage = null;

    notifyListeners();

    _subscription = _repository.watchDashboard().listen(
      (data) {
        dashboard = data;
        isLoading = false;
        errorMessage = null;

        notifyListeners();
      },
      onError: (error) {
        isLoading = false;
        errorMessage = AppErrorMessage.format(error);

        notifyListeners();
      },
    );
  }

  @override
  void notifyListeners() {
    if (_isDisposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
