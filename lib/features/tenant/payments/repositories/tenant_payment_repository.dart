import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/tenant/shared/tenant_firestore_helper.dart';

class TenantPaymentRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TenantPaymentRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  /// Theo dõi toàn bộ phiếu thanh toán của người thuê đang đăng nhập.
  Stream<List<PaymentModel>> watchMyPayments() {
    return TenantFirestoreHelper.watchByLinkedTenantIds<PaymentModel>(
      firestore: _firestore,
      auth: _auth,
      collectionName: 'payments',
      fromMap: PaymentModel.fromMap,
      sortBy: (a, b) {
        final dateA = a.createdAt ?? DateTime(2000);
        final dateB = b.createdAt ?? DateTime(2000);
        return dateB.compareTo(dateA);
      },
    );
  }

  /// Theo dõi danh sách phiếu thanh toán thuộc một hóa đơn cụ thể.
  Stream<List<PaymentModel>> watchPaymentsByInvoice(String invoiceId) {
    return watchMyPayments().map(
      (payments) =>
          payments.where((payment) => payment.invoiceId == invoiceId).toList(),
    );
  }

  /// Theo dõi chi tiết một phiếu thanh toán theo thời gian thực.
  Stream<PaymentModel?> watchPaymentById(String paymentId) {
    if (paymentId.trim().isEmpty) {
      return Stream.error(Exception('ID giao dịch không hợp lệ.'));
    }

    return _firestore.collection('payments').doc(paymentId).snapshots().map((
      doc,
    ) {
      if (!doc.exists || doc.data() == null) return null;
      return PaymentModel.fromMap(doc.id, doc.data()!);
    });
  }
}
