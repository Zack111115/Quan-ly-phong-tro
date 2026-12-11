class AdminDashboardModel {
  final int totalOwners;
  final int totalTenants;
  final int totalAdmins;
  final int activeUsers;
  final int inactiveUsers;
  final int pendingUsers;

  final int totalProperties;
  final int totalRooms;
  final int availableRooms;
  final int occupiedRooms;
  final int maintenanceRooms;

  final int totalContracts;
  final int activeContracts;
  final int terminatedContracts;

  final int totalInvoices;
  final int unpaidInvoices;

  final int totalPayments;
  final int pendingPayments;

  final int totalConfirmedRevenue;
  final int totalPendingPaymentAmount;
  final int totalOutstandingInvoiceAmount;

  const AdminDashboardModel({
    this.totalOwners = 0,
    this.totalTenants = 0,
    this.totalAdmins = 0,
    this.activeUsers = 0,
    this.inactiveUsers = 0,
    this.pendingUsers = 0,
    this.totalProperties = 0,
    this.totalRooms = 0,
    this.availableRooms = 0,
    this.occupiedRooms = 0,
    this.maintenanceRooms = 0,
    this.totalContracts = 0,
    this.activeContracts = 0,
    this.terminatedContracts = 0,
    this.totalInvoices = 0,
    this.unpaidInvoices = 0,
    this.totalPayments = 0,
    this.pendingPayments = 0,
    this.totalConfirmedRevenue = 0,
    this.totalPendingPaymentAmount = 0,
    this.totalOutstandingInvoiceAmount = 0,
  });

  int get totalUsers => totalOwners + totalTenants + totalAdmins;

  double get occupancyRate =>
      totalRooms == 0 ? 0 : (occupiedRooms / totalRooms) * 100;
}
