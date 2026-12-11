import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';

class AdminMonthlyRevenue {
  final int year;
  final int month;
  final int revenue;

  const AdminMonthlyRevenue({
    required this.year,
    required this.month,
    required this.revenue,
  });

  String get shortLabel => '${month.toString().padLeft(2, '0')}/${year % 100}';
}

class AdminPropertyRevenueItem {
  final String propertyName;
  final int revenue;
  final int paymentCount;

  const AdminPropertyRevenueItem({
    required this.propertyName,
    required this.revenue,
    required this.paymentCount,
  });
}

class AdminViewingRequest {
  final String id;
  final String ownerId;
  final String tenantUserId;
  final String tenantName;
  final String tenantPhone;
  final String tenantEmail;
  final String propertyId;
  final String propertyName;
  final String roomId;
  final String roomCode;
  final String roomName;
  final int rentPrice;
  final double area;
  final int floor;
  final String tenantMessage;
  final String status;
  final String ownerResponse;
  final DateTime? createdAt;
  final DateTime? respondedAt;

  const AdminViewingRequest({
    required this.id,
    required this.ownerId,
    required this.tenantUserId,
    required this.tenantName,
    required this.tenantPhone,
    required this.tenantEmail,
    required this.propertyId,
    required this.propertyName,
    required this.roomId,
    required this.roomCode,
    required this.roomName,
    required this.rentPrice,
    required this.area,
    required this.floor,
    required this.tenantMessage,
    required this.status,
    required this.ownerResponse,
    this.createdAt,
    this.respondedAt,
  });

  factory AdminViewingRequest.fromMap(String id, Map<String, dynamic> map) {
    return AdminViewingRequest(
      id: id,
      ownerId: map['ownerId'] as String? ?? '',
      tenantUserId: map['tenantUserId'] as String? ?? '',
      tenantName: map['tenantName'] as String? ?? '',
      tenantPhone: map['tenantPhone'] as String? ?? '',
      tenantEmail: map['tenantEmail'] as String? ?? '',
      propertyId: map['propertyId'] as String? ?? '',
      propertyName: map['propertyName'] as String? ?? '',
      roomId: map['roomId'] as String? ?? '',
      roomCode: map['roomCode'] as String? ?? '',
      roomName: map['roomName'] as String? ?? '',
      rentPrice: (map['rentPrice'] as num?)?.toInt() ?? 0,
      area: (map['area'] as num?)?.toDouble() ?? 0,
      floor: (map['floor'] as num?)?.toInt() ?? 1,
      tenantMessage: map['tenantMessage'] as String? ?? '',
      status: map['status'] as String? ?? 'pending',
      ownerResponse: map['ownerResponse'] as String? ?? '',
      createdAt: _parseDate(map['createdAt']),
      respondedAt: _parseDate(map['respondedAt']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

class AdminSystemStatistics {
  final int totalRevenue;
  final int revenueThisMonth;
  final int revenueLastMonth;
  final double monthGrowthPercent;
  final List<AdminMonthlyRevenue> monthlyRevenue;

  final int totalBilled;
  final int totalCollected;
  final int totalDebt;
  final double collectionRate;

  final int rentTotal;
  final int electricityTotal;
  final int waterTotal;
  final int serviceTotal;
  final int otherTotal;

  final int cashAmount;
  final int bankTransferAmount;
  final int confirmedCount;
  final int pendingCount;
  final int rejectedCount;

  final int totalRooms;
  final int occupiedRooms;
  final int availableRooms;
  final int maintenanceRooms;

  final List<AdminPropertyRevenueItem> topProperties;

  const AdminSystemStatistics({
    this.totalRevenue = 0,
    this.revenueThisMonth = 0,
    this.revenueLastMonth = 0,
    this.monthGrowthPercent = 0,
    this.monthlyRevenue = const [],
    this.totalBilled = 0,
    this.totalCollected = 0,
    this.totalDebt = 0,
    this.collectionRate = 0,
    this.rentTotal = 0,
    this.electricityTotal = 0,
    this.waterTotal = 0,
    this.serviceTotal = 0,
    this.otherTotal = 0,
    this.cashAmount = 0,
    this.bankTransferAmount = 0,
    this.confirmedCount = 0,
    this.pendingCount = 0,
    this.rejectedCount = 0,
    this.totalRooms = 0,
    this.occupiedRooms = 0,
    this.availableRooms = 0,
    this.maintenanceRooms = 0,
    this.topProperties = const [],
  });

  double get occupancyRate =>
      totalRooms == 0 ? 0 : (occupiedRooms / totalRooms) * 100;

  /// Tổng hợp toàn bộ số liệu thống kê hệ thống từ danh sách phòng, hóa đơn và thanh toán.
  factory AdminSystemStatistics.computeFrom({
    required List<RoomModel> rooms,
    required List<InvoiceModel> invoices,
    required List<PaymentModel> payments,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final thisMonthStart = DateTime(now.year, now.month);
    final lastMonthStart = DateTime(now.year, now.month - 1);

    // 6 tháng gần nhất theo thứ tự thời gian.
    final monthBuckets = <DateTime, int>{};
    for (int offset = 5; offset >= 0; offset--) {
      final bucket = DateTime(now.year, now.month - offset);
      monthBuckets[bucket] = 0;
    }

    int totalRevenue = 0;
    int revenueThisMonth = 0;
    int revenueLastMonth = 0;
    int cashAmount = 0;
    int bankTransferAmount = 0;
    int confirmedCount = 0;
    int pendingCount = 0;
    int rejectedCount = 0;

    final propertyTotals = <String, int>{};
    final propertyCounts = <String, int>{};

    for (final payment in payments) {
      switch (payment.status) {
        case PaymentStatus.confirmed:
          confirmedCount++;
          totalRevenue += payment.amount;

          if (payment.method == PaymentMethod.cash) {
            cashAmount += payment.amount;
          } else {
            bankTransferAmount += payment.amount;
          }

          final effectiveDate =
              payment.confirmedAt ?? payment.createdAt ?? DateTime.now();
          final monthKey = DateTime(effectiveDate.year, effectiveDate.month);
          if (monthKey == thisMonthStart) {
            revenueThisMonth += payment.amount;
          } else if (monthKey == lastMonthStart) {
            revenueLastMonth += payment.amount;
          }

          if (monthBuckets.containsKey(monthKey)) {
            monthBuckets[monthKey] =
                (monthBuckets[monthKey] ?? 0) + payment.amount;
          }

          final propName = payment.propertyName.trim().isEmpty
              ? 'Khác'
              : payment.propertyName.trim();
          propertyTotals[propName] =
              (propertyTotals[propName] ?? 0) + payment.amount;
          propertyCounts[propName] = (propertyCounts[propName] ?? 0) + 1;
        case PaymentStatus.pending:
          pendingCount++;
        case PaymentStatus.rejected:
          rejectedCount++;
      }
    }

    double growthPercent = 0;
    if (revenueLastMonth > 0) {
      growthPercent =
          ((revenueThisMonth - revenueLastMonth) / revenueLastMonth) * 100;
    } else if (revenueThisMonth > 0) {
      growthPercent = 100;
    }

    final monthlyRevenue = monthBuckets.entries
        .map(
          (entry) => AdminMonthlyRevenue(
            year: entry.key.year,
            month: entry.key.month,
            revenue: entry.value,
          ),
        )
        .toList();

    int totalBilled = 0;
    int totalCollected = 0;
    int totalDebt = 0;
    int rentTotal = 0;
    int electricityTotal = 0;
    int waterTotal = 0;
    int serviceTotal = 0;
    int otherTotal = 0;

    for (final invoice in invoices) {
      if (invoice.isCancelled) continue;
      totalBilled += invoice.totalAmount;
      totalCollected += invoice.paidAmount;
      totalDebt += invoice.remainingAmount;

      rentTotal += invoice.rentAmount;
      electricityTotal += invoice.electricityAmount;
      waterTotal += invoice.waterAmount;
      serviceTotal += invoice.serviceAmount;
      otherTotal += invoice.otherAmount;
    }

    final double collectionRate =
        totalBilled == 0 ? 0 : (totalCollected / totalBilled) * 100;

    int occupiedRooms = 0;
    int availableRooms = 0;
    int maintenanceRooms = 0;
    for (final room in rooms) {
      switch (room.status) {
        case 'occupied':
          occupiedRooms++;
        case 'maintenance':
          maintenanceRooms++;
        default:
          availableRooms++;
      }
    }

    final topProperties = propertyTotals.entries
        .map(
          (e) => AdminPropertyRevenueItem(
            propertyName: e.key,
            revenue: e.value,
            paymentCount: propertyCounts[e.key] ?? 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.revenue.compareTo(a.revenue));

    return AdminSystemStatistics(
      totalRevenue: totalRevenue,
      revenueThisMonth: revenueThisMonth,
      revenueLastMonth: revenueLastMonth,
      monthGrowthPercent: growthPercent,
      monthlyRevenue: monthlyRevenue,
      totalBilled: totalBilled,
      totalCollected: totalCollected,
      totalDebt: totalDebt,
      collectionRate: collectionRate,
      rentTotal: rentTotal,
      electricityTotal: electricityTotal,
      waterTotal: waterTotal,
      serviceTotal: serviceTotal,
      otherTotal: otherTotal,
      cashAmount: cashAmount,
      bankTransferAmount: bankTransferAmount,
      confirmedCount: confirmedCount,
      pendingCount: pendingCount,
      rejectedCount: rejectedCount,
      totalRooms: rooms.length,
      occupiedRooms: occupiedRooms,
      availableRooms: availableRooms,
      maintenanceRooms: maintenanceRooms,
      topProperties: topProperties.take(5).toList(),
    );
  }
}
