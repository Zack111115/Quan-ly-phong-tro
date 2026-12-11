import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/dashboard/models/dashboard_model.dart';
import 'package:roomease/features/owner/dashboard/repositories/dashboard_repository.dart';

class DashboardViewModel extends ChangeNotifier {
  final DashboardRepository _repository;

  late Stream<DashboardModel> dashboardStream;

  DashboardViewModel({DashboardRepository? repository})
    : _repository = repository ?? DashboardRepository() {
    dashboardStream = _repository.watchDashboard();
  }

  // Tải lại dữ liệu Dashboard.
  void refresh() {
    dashboardStream = _repository.watchDashboard();
    notifyListeners();
  }
}
