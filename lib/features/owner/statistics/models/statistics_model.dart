class StatisticsMonth {
  final int month;
  final int year;
  final int revenue;

  const StatisticsMonth({
    required this.month,
    required this.year,
    required this.revenue,
  });

  String get label => '$month/$year';
}

class StatisticsModel {
  // Doanh thu theo thời gian
  final int thisMonthRevenue;
  final int lastMonthRevenue;
  final int totalRevenue;
  final int averageMonthlyRevenue;

  // Dòng tiền & công nợ
  final int totalBilled;
  final int totalCollected;
  final int outstandingDebt;

  // Trạng thái hóa đơn
  final int totalInvoices;
  final int paidInvoices;
  final int unpaidInvoices;
  final int overdueInvoices;

  // Cơ cấu nguồn thu (từ hóa đơn hợp lệ)
  final int rentRevenue;
  final int electricityRevenue;
  final int waterRevenue;
  final int serviceAndOtherRevenue;

  // Phương thức thanh toán (từ phiếu thu đã xác nhận)
  final int cashRevenue;
  final int cashCount;
  final int bankTransferRevenue;
  final int bankTransferCount;

  // Doanh thu 6 tháng gần nhất
  final List<StatisticsMonth> monthlyRevenues;

  const StatisticsModel({
    this.thisMonthRevenue = 0,
    this.lastMonthRevenue = 0,
    this.totalRevenue = 0,
    this.averageMonthlyRevenue = 0,
    this.totalBilled = 0,
    this.totalCollected = 0,
    this.outstandingDebt = 0,
    this.totalInvoices = 0,
    this.paidInvoices = 0,
    this.unpaidInvoices = 0,
    this.overdueInvoices = 0,
    this.rentRevenue = 0,
    this.electricityRevenue = 0,
    this.waterRevenue = 0,
    this.serviceAndOtherRevenue = 0,
    this.cashRevenue = 0,
    this.cashCount = 0,
    this.bankTransferRevenue = 0,
    this.bankTransferCount = 0,
    this.monthlyRevenues = const [],
  });

  /// % tăng trưởng doanh thu tháng này so với tháng trước.
  /// Trả về null nếu tháng trước không có doanh thu.
  double? get growthPercentage {
    if (lastMonthRevenue <= 0) return null;
    return ((thisMonthRevenue - lastMonthRevenue) / lastMonthRevenue) * 100;
  }

  /// Tỷ lệ thu hồi tiền trên tổng giá trị hóa đơn đã phát hành.
  double get collectionRate {
    if (totalBilled <= 0) return 0;
    return (totalCollected / totalBilled).clamp(0.0, 1.0);
  }

  /// Tổng giá trị cơ cấu nguồn thu.
  int get totalBreakdownRevenue =>
      rentRevenue + electricityRevenue + waterRevenue + serviceAndOtherRevenue;

  int get maxMonthlyRevenue {
    if (monthlyRevenues.isEmpty) return 0;

    return monthlyRevenues
        .map((item) => item.revenue)
        .reduce((a, b) => a > b ? a : b);
  }
}
