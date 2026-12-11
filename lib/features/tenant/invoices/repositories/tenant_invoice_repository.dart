import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/tenant/shared/tenant_firestore_helper.dart';

class TenantInvoiceRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TenantInvoiceRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  /// Theo dõi danh sách hóa đơn của người thuê đang đăng nhập.
  Stream<List<InvoiceModel>> watchMyInvoices() {
    return TenantFirestoreHelper.watchByLinkedTenantIds<InvoiceModel>(
      firestore: _firestore,
      auth: _auth,
      collectionName: 'invoices',
      fromMap: InvoiceModel.fromMap,
      sortBy: (a, b) {
        final yearCompare = b.billingYear.compareTo(a.billingYear);
        if (yearCompare != 0) return yearCompare;
        return b.billingMonth.compareTo(a.billingMonth);
      },
    );
  }

  /// Theo dõi chi tiết một hóa đơn theo thời gian thực.
  Stream<InvoiceModel?> watchInvoiceById(String invoiceId) {
    if (invoiceId.trim().isEmpty) {
      return Stream.error(Exception('ID hóa đơn không hợp lệ.'));
    }

    return _firestore.collection('invoices').doc(invoiceId).snapshots().map((
      doc,
    ) {
      if (!doc.exists || doc.data() == null) return null;
      return InvoiceModel.fromMap(doc.id, doc.data()!);
    });
  }
}
