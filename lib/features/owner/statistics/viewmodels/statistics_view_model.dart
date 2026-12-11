import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/statistics/models/statistics_model.dart';
import 'package:roomease/features/owner/statistics/repositories/statistics_repository.dart';

class StatisticsViewModel extends ChangeNotifier {
  final StatisticsRepository _repository;

  late Stream<StatisticsModel> statisticsStream;

  StatisticsViewModel({StatisticsRepository? repository})
    : _repository = repository ?? StatisticsRepository() {
    statisticsStream = _repository.watchStatistics();
  }

  void refresh() {
    statisticsStream = _repository.watchStatistics();
    notifyListeners();
  }
}
