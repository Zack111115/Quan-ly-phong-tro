import 'package:roomease/features/owner/invoices/models/invoice_model.dart';

class DashboardActivity {
  final String type;
  final String title;
  final DateTime? date;

  const DashboardActivity({required this.type, required this.title, this.date});
}

class DashboardModel {
  // Phòng
  final int totalRooms;
  final int occupiedRooms;
  final int availableRooms;
  final int maintenanceRooms;

  // Người thuê
  final int activeTenants;

  // Hợp đồng
  final int totalContracts;
  final int expiringContracts;

  // Hóa đơn
  final int totalInvoices;
  final int unpaidInvoices;
  final int paidInvoices;

  // Thanh toán
  final int revenueThisMonth;
  final int outstandingDebt;
  final int pendingPayments;

  // Dữ liệu gần đây
  final List<InvoiceModel> recentInvoices;
  final List<DashboardActivity> recentActivities;

  const DashboardModel({
    this.totalRooms = 0,
    this.occupiedRooms = 0,
    this.availableRooms = 0,
    this.maintenanceRooms = 0,
    this.activeTenants = 0,
    this.totalContracts = 0,
    this.expiringContracts = 0,
    this.totalInvoices = 0,
    this.unpaidInvoices = 0,
    this.paidInvoices = 0,
    this.revenueThisMonth = 0,
    this.outstandingDebt = 0,
    this.pendingPayments = 0,
    this.recentInvoices = const [],
    this.recentActivities = const [],
  });

  // Tương thích với tên thuộc tính cũ.
  int get monthlyRevenue => revenueThisMonth;

  double get occupancyRate {
    if (totalRooms == 0) return 0;

    return occupiedRooms / totalRooms;
  }
}
