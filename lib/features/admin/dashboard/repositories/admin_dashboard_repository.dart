import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:roomease/features/admin/dashboard/models/admin_dashboard_model.dart';

class AdminDashboardRepository {
  final FirebaseFirestore _firestore;

  AdminDashboardRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Lấy toàn bộ số liệu tổng quan Dashboard Admin.
  Future<AdminDashboardModel> getDashboardData() async {
    final snapshots = await Future.wait<QuerySnapshot<Map<String, dynamic>>>([
      _firestore.collection('users').get(),
      _firestore.collection('properties').get(),
      _firestore.collection('rooms').get(),
      _firestore.collection('contracts').get(),
      _firestore.collection('invoices').get(),
      _firestore.collection('payments').get(),
    ]);

    final userDocs = snapshots[0].docs;
    final propertyDocs = snapshots[1].docs;
    final roomDocs = snapshots[2].docs;
    final contractDocs = snapshots[3].docs;
    final invoiceDocs = snapshots[4].docs;
    final paymentDocs = snapshots[5].docs;

    int totalOwners = 0;
    int totalTenants = 0;
    int totalAdmins = 0;
    int activeUsers = 0;
    int inactiveUsers = 0;
    int pendingUsers = 0;

    for (final doc in userDocs) {
      final data = doc.data();
      final role = data['role'] as String? ?? '';
      final status = data['status'] as String? ?? 'active';

      switch (role) {
        case 'owner':
          totalOwners++;
        case 'tenant':
          totalTenants++;
        case 'admin':
          totalAdmins++;
      }

      switch (status) {
        case 'active':
          activeUsers++;
        case 'inactive':
          inactiveUsers++;
        case 'pending':
          pendingUsers++;
      }
    }

    int availableRooms = 0;
    int occupiedRooms = 0;
    int maintenanceRooms = 0;
    for (final doc in roomDocs) {
      final status = doc.data()['status'] as String? ?? 'available';
      switch (status) {
        case 'available':
          availableRooms++;
        case 'occupied':
          occupiedRooms++;
        case 'maintenance':
          maintenanceRooms++;
      }
    }

    int activeContracts = 0;
    int terminatedContracts = 0;
    for (final doc in contractDocs) {
      final status = doc.data()['status'] as String? ?? 'active';
      if (status == 'terminated') {
        terminatedContracts++;
      } else {
        activeContracts++;
      }
    }

    int unpaidInvoices = 0;
    int totalOutstandingInvoiceAmount = 0;
    for (final doc in invoiceDocs) {
      final data = doc.data();
      final status = data['status'] as String? ?? 'unpaid';
      final totalAmount = (data['totalAmount'] as num?)?.toInt() ?? 0;
      final paidAmount = (data['paidAmount'] as num?)?.toInt() ?? 0;
      final remaining = totalAmount - paidAmount;

      if (status != 'cancelled' && remaining > 0) {
        unpaidInvoices++;
        totalOutstandingInvoiceAmount += remaining;
      }
    }

    int pendingPayments = 0;
    int totalConfirmedRevenue = 0;
    int totalPendingPaymentAmount = 0;
    for (final doc in paymentDocs) {
      final data = doc.data();
      final status = data['status'] as String? ?? 'pending';
      final amount = (data['amount'] as num?)?.toInt() ?? 0;
      if (status == 'confirmed') {
        totalConfirmedRevenue += amount;
      } else if (status == 'pending') {
        pendingPayments++;
        totalPendingPaymentAmount += amount;
      }
    }

    return AdminDashboardModel(
      totalOwners: totalOwners,
      totalTenants: totalTenants,
      totalAdmins: totalAdmins,
      activeUsers: activeUsers,
      inactiveUsers: inactiveUsers,
      pendingUsers: pendingUsers,
      totalProperties: propertyDocs.length,
      totalRooms: roomDocs.length,
      availableRooms: availableRooms,
      occupiedRooms: occupiedRooms,
      maintenanceRooms: maintenanceRooms,
      totalContracts: contractDocs.length,
      activeContracts: activeContracts,
      terminatedContracts: terminatedContracts,
      totalInvoices: invoiceDocs.length,
      unpaidInvoices: unpaidInvoices,
      totalPayments: paymentDocs.length,
      pendingPayments: pendingPayments,
      totalConfirmedRevenue: totalConfirmedRevenue,
      totalPendingPaymentAmount: totalPendingPaymentAmount,
      totalOutstandingInvoiceAmount: totalOutstandingInvoiceAmount,
    );
  }
}
