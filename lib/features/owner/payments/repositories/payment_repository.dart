import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';

class PaymentRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  PaymentRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _payments =>
      _firestore.collection('payments');

  CollectionReference<Map<String, dynamic>> get _invoices =>
      _firestore.collection('invoices');

  Future<Set<String>> _tenantsForUser(String uid) async {
    final snapshot = await _firestore
        .collection('tenants')
        .where('userId', isEqualTo: uid)
        .get();
    return snapshot.docs.map((document) => document.id).toSet();
  }

  // =====================================================
  // LẤY UID CHỦ TRỌ
  // =====================================================

  String get _ownerId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Bạn cần đăng nhập lại.');
    }

    return user.uid;
  }

  // =====================================================
  // THEO DÕI TẤT CẢ GIAO DỊCH
  // =====================================================

  Stream<List<PaymentModel>> watchMyPayments() {
    final ownerId = _ownerId;

    return _payments.where('ownerId', isEqualTo: ownerId).snapshots().map((
      snapshot,
    ) {
      final payments = snapshot.docs
          .map((doc) => PaymentModel.fromMap(doc.id, doc.data()))
          .toList();

      payments.sort((a, b) {
        final dateA = a.createdAt ?? DateTime(2000);
        final dateB = b.createdAt ?? DateTime(2000);

        return dateB.compareTo(dateA);
      });

      return payments;
    });
  }

  // =====================================================
  // THEO DÕI GIAO DỊCH THEO HÓA ĐƠN
  // =====================================================

  Stream<List<PaymentModel>> watchPaymentsByInvoice(String invoiceId) {
    final ownerId = _ownerId;

    if (invoiceId.trim().isEmpty) {
      throw Exception('ID hóa đơn không hợp lệ.');
    }

    return _payments
        .where('ownerId', isEqualTo: ownerId)
        .where('invoiceId', isEqualTo: invoiceId)
        .snapshots()
        .map((snapshot) {
          final payments = snapshot.docs
              .map((doc) => PaymentModel.fromMap(doc.id, doc.data()))
              .toList();

          payments.sort((a, b) {
            final dateA = a.createdAt ?? DateTime(2000);
            final dateB = b.createdAt ?? DateTime(2000);

            return dateB.compareTo(dateA);
          });

          return payments;
        });
  }

  // =====================================================
  // LẤY CHI TIẾT GIAO DỊCH
  // =====================================================

  Future<PaymentModel?> getPaymentById(String paymentId) async {
    final ownerId = _ownerId;

    if (paymentId.trim().isEmpty) {
      throw Exception('ID giao dịch không hợp lệ.');
    }

    final snapshot = await _payments.doc(paymentId).get();

    if (!snapshot.exists) {
      return null;
    }

    final data = snapshot.data();

    if (data == null || data['ownerId'] != ownerId) {
      throw Exception('Bạn không có quyền xem giao dịch này.');
    }

    return PaymentModel.fromMap(snapshot.id, data);
  }

  // =====================================================
  // TẠO GIAO DỊCH THANH TOÁN
  // =====================================================

  Future<String> createPayment({
    required InvoiceModel invoice,
    required int amount,
    required PaymentMethod method,
    String transactionCode = '',
    String note = '',
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('Bạn cần đăng nhập lại.');
    }
    final creatorId = currentUser.uid;

    // ---------------------------------------------------
    // 1. Kiểm tra dữ liệu đầu vào
    // ---------------------------------------------------

    if (invoice.id.trim().isEmpty) {
      throw Exception('Hóa đơn không hợp lệ.');
    }

    if (invoice.ownerId.isEmpty) {
      throw Exception('Không xác định được chủ trọ của hóa đơn.');
    }
    final ownerId = invoice.ownerId;
    final tenantSnapshot = await _tenantsForUser(creatorId);

    if (amount <= 0) {
      throw Exception('Số tiền thanh toán phải lớn hơn 0.');
    }

    if (transactionCode.trim().length > 100) {
      throw Exception('Mã giao dịch không được vượt quá 100 ký tự.');
    }

    if (note.trim().length > 500) {
      throw Exception('Ghi chú không được vượt quá 500 ký tự.');
    }

    // ---------------------------------------------------
    // 2. Tạo reference
    // ---------------------------------------------------

    final paymentReference = _payments.doc();

    final invoiceReference = _invoices.doc(invoice.id);

    // ---------------------------------------------------
    // 3. Tạo giao dịch trong transaction
    // ---------------------------------------------------

    await _firestore.runTransaction((transaction) async {
      final invoiceSnapshot = await transaction.get(invoiceReference);

      if (!invoiceSnapshot.exists) {
        throw Exception('Hóa đơn không tồn tại.');
      }

      final invoiceData = invoiceSnapshot.data();

      if (invoiceData == null || invoiceData['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền sử dụng hóa đơn này.');
      }

      final tenantIds = List<String>.from(
        invoiceData['tenantIds'] ?? const [],
      );
      final isOwner = creatorId == ownerId;
      final isLinkedTenant = tenantIds.any(tenantSnapshot.contains);
      if (!isOwner && !isLinkedTenant) {
        throw Exception('Bạn không thuộc hợp đồng của hóa đơn này.');
      }

      if (invoiceData['status'] == 'cancelled') {
        throw Exception('Không thể thanh toán hóa đơn đã hủy.');
      }

      final totalAmount = (invoiceData['totalAmount'] as num?)?.toInt() ?? 0;

      final paidAmount = (invoiceData['paidAmount'] as num?)?.toInt() ?? 0;

      final remainingAmount = totalAmount - paidAmount;

      if (remainingAmount <= 0) {
        throw Exception('Hóa đơn đã được thanh toán đầy đủ.');
      }

      if (amount > remainingAmount) {
        throw Exception(
          'Số tiền thanh toán vượt quá số tiền còn nợ '
          '($remainingAmount đ).',
        );
      }

      // -------------------------------------------------
      // 4. Tạo PaymentModel
      // -------------------------------------------------

      final payment = PaymentModel(
        id: paymentReference.id,
        ownerId: ownerId,
        invoiceId: invoice.id,
        contractId: invoiceData['contractId'] as String? ?? '',
        tenantIds: List<String>.from(invoiceData['tenantIds'] ?? const []),
        tenantUserIds: List<String>.from(invoiceData['tenantUserIds'] ?? const []),
        invoiceCode: invoiceData['invoiceCode'] as String? ?? '',
        propertyName: invoiceData['propertyName'] as String? ?? '',
        roomName: invoiceData['roomName'] as String? ?? '',
        tenantNames: List<String>.from(invoiceData['tenantNames'] ?? const []),
        amount: amount,
        method: method,
        status: PaymentStatus.pending,
        transactionCode: transactionCode.trim(),
        note: note.trim(),
        createdBy: creatorId,
      );

      // -------------------------------------------------
      // 5. Lưu giao dịch
      // -------------------------------------------------

      transaction.set(paymentReference, payment.toCreateMap());
    });

    return paymentReference.id;
  }

  // =====================================================
  // XÁC NHẬN THANH TOÁN
  // =====================================================

  Future<void> confirmPayment(String paymentId) async {
    final ownerId = _ownerId;

    if (paymentId.trim().isEmpty) {
      throw Exception('ID giao dịch không hợp lệ.');
    }

    final paymentReference = _payments.doc(paymentId);

    await _firestore.runTransaction((transaction) async {
      // -------------------------------------------------
      // 1. Đọc giao dịch
      // -------------------------------------------------

      final paymentSnapshot = await transaction.get(paymentReference);

      if (!paymentSnapshot.exists) {
        throw Exception('Giao dịch không tồn tại.');
      }

      final paymentData = paymentSnapshot.data();

      if (paymentData == null || paymentData['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền xác nhận giao dịch này.');
      }

      if (paymentData['status'] != 'pending') {
        throw Exception('Giao dịch không còn ở trạng thái chờ xác nhận.');
      }

      // -------------------------------------------------
      // 2. Đọc hóa đơn liên quan
      // -------------------------------------------------

      final invoiceId = paymentData['invoiceId'] as String? ?? '';

      if (invoiceId.isEmpty) {
        throw Exception('Giao dịch không liên kết với hóa đơn.');
      }

      final invoiceReference = _invoices.doc(invoiceId);

      final invoiceSnapshot = await transaction.get(invoiceReference);

      if (!invoiceSnapshot.exists) {
        throw Exception('Hóa đơn liên quan không tồn tại.');
      }

      final invoiceData = invoiceSnapshot.data();

      if (invoiceData == null || invoiceData['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền cập nhật hóa đơn này.');
      }

      // -------------------------------------------------
      // 3. Kiểm tra trạng thái hóa đơn
      // -------------------------------------------------

      if (invoiceData['status'] == 'cancelled') {
        throw Exception('Hóa đơn đã bị hủy.');
      }

      final totalAmount = (invoiceData['totalAmount'] as num?)?.toInt() ?? 0;

      final paidAmount = (invoiceData['paidAmount'] as num?)?.toInt() ?? 0;

      final paymentAmount = (paymentData['amount'] as num?)?.toInt() ?? 0;

      if (paymentAmount <= 0) {
        throw Exception('Số tiền giao dịch không hợp lệ.');
      }

      final newPaidAmount = paidAmount + paymentAmount;

      if (newPaidAmount > totalAmount) {
        throw Exception(
          'Không thể xác nhận vì tổng tiền thanh toán vượt quá hóa đơn.',
        );
      }

      // -------------------------------------------------
      // 4. Xác định trạng thái hóa đơn
      // -------------------------------------------------

      final newInvoiceStatus = newPaidAmount >= totalAmount
          ? 'paid'
          : 'partial';

      // -------------------------------------------------
      // 5. Cập nhật giao dịch
      // -------------------------------------------------

      transaction.update(paymentReference, {
        'status': 'confirmed',
        'confirmedBy': ownerId,
        'confirmedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // -------------------------------------------------
      // 6. Cập nhật hóa đơn
      // -------------------------------------------------

      transaction.update(invoiceReference, {
        'paidAmount': newPaidAmount,
        'status': newInvoiceStatus,
        'lastPaymentId': paymentId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // =====================================================
  // TỪ CHỐI GIAO DỊCH
  // =====================================================

  Future<void> rejectPayment({
    required String paymentId,
    String reason = '',
  }) async {
    final ownerId = _ownerId;

    if (paymentId.trim().isEmpty) {
      throw Exception('ID giao dịch không hợp lệ.');
    }

    if (reason.trim().length > 500) {
      throw Exception('Lý do từ chối không được vượt quá 500 ký tự.');
    }

    final reference = _payments.doc(paymentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        throw Exception('Giao dịch không tồn tại.');
      }

      final data = snapshot.data();

      if (data == null || data['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền từ chối giao dịch này.');
      }

      if (data['status'] != 'pending') {
        throw Exception('Chỉ có thể từ chối giao dịch đang chờ xác nhận.');
      }

      final oldNote = data['note'] as String? ?? '';

      final newNote = reason.trim().isEmpty
          ? oldNote
          : oldNote.isEmpty
          ? 'Lý do từ chối: ${reason.trim()}'
          : '$oldNote\nLý do từ chối: ${reason.trim()}';

      transaction.update(reference, {
        'status': 'rejected',
        'note': newNote,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
