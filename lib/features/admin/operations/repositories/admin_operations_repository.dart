import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:roomease/features/admin/operations/models/admin_system_statistics.dart';
import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';

/// Repository phục vụ Admin theo dõi toàn bộ nhà trọ, phòng, hợp đồng, hóa đơn, giao dịch và yêu cầu xem phòng.
class AdminOperationsRepository {
  final FirebaseFirestore _firestore;

  AdminOperationsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<PropertyModel>> watchProperties() {
    return _firestore.collection('properties').snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => PropertyModel.fromDocument(doc))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<RoomModel>> watchRooms() {
    return _firestore.collection('rooms').snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => RoomModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.roomCode.compareTo(b.roomCode));
      return list;
    });
  }

  Stream<List<ContractModel>> watchContracts() {
    return _firestore.collection('contracts').snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => ContractModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) {
        final da = a.createdAt ?? a.startDate;
        final db = b.createdAt ?? b.startDate;
        return db.compareTo(da);
      });
      return list;
    });
  }

  Stream<List<InvoiceModel>> watchInvoices() {
    return _firestore.collection('invoices').snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => InvoiceModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) {
        final yearCmp = b.billingYear.compareTo(a.billingYear);
        if (yearCmp != 0) return yearCmp;
        final monthCmp = b.billingMonth.compareTo(a.billingMonth);
        if (monthCmp != 0) return monthCmp;
        return b.dueDate.compareTo(a.dueDate);
      });
      return list;
    });
  }

  Stream<List<PaymentModel>> watchPayments() {
    return _firestore.collection('payments').snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => PaymentModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) {
        final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return db.compareTo(da);
      });
      return list;
    });
  }

  Stream<List<AdminViewingRequest>> watchViewingRequests() {
    return _firestore.collection('roomViewingRequests').snapshots().map((
      snapshot,
    ) {
      final list = snapshot.docs
          .map((doc) => AdminViewingRequest.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) {
        final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return db.compareTo(da);
      });
      return list;
    });
  }

  /// Admin có quyền xóa yêu cầu xem phòng theo `firestore.rules`.
  Future<void> deleteViewingRequest(String requestId) async {
    await _firestore
        .collection('roomViewingRequests')
        .doc(requestId)
        .delete();
  }

  /// Tải đồng bộ dữ liệu thống kê toàn hệ thống.
  Future<AdminSystemStatistics> getSystemStatistics() async {
    final results = await Future.wait<QuerySnapshot<Map<String, dynamic>>>([
      _firestore.collection('rooms').get(),
      _firestore.collection('invoices').get(),
      _firestore.collection('payments').get(),
    ]);

    final rooms = results[0].docs
        .map((doc) => RoomModel.fromMap(doc.id, doc.data()))
        .toList();
    final invoices = results[1].docs
        .map((doc) => InvoiceModel.fromMap(doc.id, doc.data()))
        .toList();
    final payments = results[2].docs
        .map((doc) => PaymentModel.fromMap(doc.id, doc.data()))
        .toList();

    return AdminSystemStatistics.computeFrom(
      rooms: rooms,
      invoices: invoices,
      payments: payments,
    );
  }
}
