import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';

class InvoiceRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  InvoiceRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _invoices =>
      _firestore.collection('invoices');

  CollectionReference<Map<String, dynamic>> get _contracts =>
      _firestore.collection('contracts');

  String get _ownerId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Bạn cần đăng nhập lại.');
    }

    return user.uid;
  }

  // =====================================================
  // THEO DÕI DANH SÁCH HÓA ĐƠN
  // =====================================================

  Stream<List<InvoiceModel>> watchMyInvoices() {
    final ownerId = _ownerId;

    return _invoices.where('ownerId', isEqualTo: ownerId).snapshots().map((
      snapshot,
    ) {
      final invoices = snapshot.docs
          .map((doc) => InvoiceModel.fromMap(doc.id, doc.data()))
          .toList();

      invoices.sort((a, b) {
        final yearCompare = b.billingYear.compareTo(a.billingYear);

        if (yearCompare != 0) return yearCompare;

        return b.billingMonth.compareTo(a.billingMonth);
      });

      return invoices;
    });
  }

  // =====================================================
  // THEO DÕI HÓA ĐƠN THEO NHÀ TRỌ
  // =====================================================

  Stream<List<InvoiceModel>> watchInvoicesByProperty(String propertyId) {
    final ownerId = _ownerId;

    if (propertyId.trim().isEmpty) {
      throw Exception('ID nhà trọ không hợp lệ.');
    }

    return _invoices
        .where('ownerId', isEqualTo: ownerId)
        .where('propertyId', isEqualTo: propertyId)
        .snapshots()
        .map((snapshot) {
          final invoices = snapshot.docs
              .map((doc) => InvoiceModel.fromMap(doc.id, doc.data()))
              .toList();

          invoices.sort((a, b) {
            final yearCompare = b.billingYear.compareTo(a.billingYear);

            if (yearCompare != 0) return yearCompare;

            return b.billingMonth.compareTo(a.billingMonth);
          });

          return invoices;
        });
  }

  // =====================================================
  // LẤY CHI TIẾT HÓA ĐƠN
  // =====================================================

  Future<InvoiceModel?> getInvoiceById(String invoiceId) async {
    if (invoiceId.trim().isEmpty) {
      throw Exception('ID hóa đơn không hợp lệ.');
    }

    final snapshot = await _invoices.doc(invoiceId).get();

    if (!snapshot.exists) return null;

    final data = snapshot.data();

    if (data == null || data['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền xem hóa đơn này.');
    }

    return InvoiceModel.fromMap(snapshot.id, data);
  }

  // =====================================================
  // TẠO HÓA ĐƠN TỪ HỢP ĐỒNG
  // =====================================================

  Future<String> createInvoice({
    required ContractModel contract,
    required int billingMonth,
    required int billingYear,
    required DateTime dueDate,

    required double electricityPrevious,
    required double electricityCurrent,
    required int electricityUnitPrice,

    required double waterPrevious,
    required double waterCurrent,
    required int waterUnitPrice,

    List<InvoiceServiceItem> serviceItems = const [],

    String otherDescription = '',
    int otherAmount = 0,
    String note = '',
  }) async {
    final ownerId = _ownerId;

    // ---------------------------------------------------
    // 1. Kiểm tra thông tin kỳ hóa đơn
    // ---------------------------------------------------

    if (billingMonth < 1 || billingMonth > 12) {
      throw Exception('Tháng hóa đơn không hợp lệ.');
    }

    if (billingYear < 2020 || billingYear > 2100) {
      throw Exception('Năm hóa đơn không hợp lệ.');
    }

    if (serviceItems.length > 30) {
      throw Exception('Mỗi hóa đơn tối đa 30 dịch vụ.');
    }

    if (contract.id.trim().isEmpty) {
      throw Exception('Hợp đồng không hợp lệ.');
    }

    if (contract.status == ContractStatus.terminated) {
      throw Exception('Không thể tạo hóa đơn từ hợp đồng đã chấm dứt.');
    }

    if (contract.ownerId != ownerId) {
      throw Exception('Hợp đồng không thuộc quyền quản lý của bạn.');
    }

    // ---------------------------------------------------
    // 2. Kiểm tra chỉ số điện, nước
    // ---------------------------------------------------

    if (electricityPrevious < 0 ||
        electricityCurrent < electricityPrevious ||
        electricityUnitPrice < 0) {
      throw Exception('Thông tin chỉ số điện không hợp lệ.');
    }

    if (waterPrevious < 0 ||
        waterCurrent < waterPrevious ||
        waterUnitPrice < 0) {
      throw Exception('Thông tin chỉ số nước không hợp lệ.');
    }

    if (otherAmount < 0) {
      throw Exception('Khoản phát sinh không hợp lệ.');
    }

    // ---------------------------------------------------
    // 3. Tính tiền điện và nước
    // ---------------------------------------------------

    final electricityUsed = electricityCurrent - electricityPrevious;

    final waterUsed = waterCurrent - waterPrevious;

    final electricityAmount = (electricityUsed * electricityUnitPrice).round();

    final waterAmount = (waterUsed * waterUnitPrice).round();

    // ---------------------------------------------------
    // 4. Kiểm tra và tính tiền dịch vụ
    // ---------------------------------------------------

    final normalizedServices = <InvoiceServiceItem>[];

    for (final item in serviceItems) {
      if (item.name.trim().isEmpty) {
        throw Exception('Tên dịch vụ không được để trống.');
      }

      if (item.quantity < 0 || item.unitPrice < 0) {
        throw Exception('Thông tin dịch vụ không hợp lệ.');
      }

      normalizedServices.add(
        InvoiceServiceItem(
          serviceId: item.serviceId,
          name: item.name.trim(),
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          amount: (item.quantity * item.unitPrice).round(),
        ),
      );
    }

    final serviceAmount = normalizedServices.fold<int>(
      0,
      (total, item) => total + item.amount,
    );

    // ---------------------------------------------------
    // 5. Tính tổng hóa đơn
    // ---------------------------------------------------

    final rentAmount = contract.monthlyRent;

    if (rentAmount < 0) {
      throw Exception('Tiền thuê phòng không hợp lệ.');
    }

    final totalAmount = InvoiceModel.calculateTotal(
      rentAmount: rentAmount,
      electricityAmount: electricityAmount,
      waterAmount: waterAmount,
      serviceAmount: serviceAmount,
      otherAmount: otherAmount,
    );

    // ---------------------------------------------------
    // 6. Tạo ID hóa đơn duy nhất theo hợp đồng và kỳ
    // ---------------------------------------------------

    final monthText = billingMonth.toString().padLeft(2, '0');

    final invoiceId = '${contract.id}_${billingYear}_$monthText';

    final invoiceReference = _invoices.doc(invoiceId);

    final contractReference = _contracts.doc(contract.id);

    // ---------------------------------------------------
    // 7. Kiểm tra và tạo hóa đơn trong transaction
    // ---------------------------------------------------

    await _firestore.runTransaction((transaction) async {
      final contractSnapshot = await transaction.get(contractReference);

      final invoiceSnapshot = await transaction.get(invoiceReference);

      if (!contractSnapshot.exists) {
        throw Exception('Hợp đồng không tồn tại.');
      }

      if (invoiceSnapshot.exists) {
        throw Exception(
          'Hợp đồng này đã có hóa đơn tháng $billingMonth/$billingYear.',
        );
      }

      final contractData = contractSnapshot.data();

      if (contractData == null || contractData['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền sử dụng hợp đồng này.');
      }

      if (contractData['status'] == 'terminated') {
        throw Exception('Hợp đồng đã chấm dứt.');
      }

      final contractStart = _readDate(contractData['startDate']);
      final contractEnd = _readDate(contractData['endDate']);

      if (contractStart == null || contractEnd == null) {
        throw Exception('Thời hạn hợp đồng không hợp lệ.');
      }

      // Kỳ hóa đơn phải giao với thời gian hợp đồng.
      final periodStart = DateTime(billingYear, billingMonth, 1);

      final periodEnd = DateTime(billingYear, billingMonth + 1, 0, 23, 59, 59);

      if (periodStart.isAfter(contractEnd) ||
          periodEnd.isBefore(contractStart)) {
        throw Exception('Kỳ hóa đơn không nằm trong thời hạn hợp đồng.');
      }

      final actualRent = (contractData['monthlyRent'] as num?)?.toInt() ?? 0;

      if (actualRent != rentAmount) {
        throw Exception(
          'Tiền thuê hợp đồng đã thay đổi. Vui lòng tải lại dữ liệu.',
        );
      }

      final propertyName = contractData['propertyName'] as String? ?? '';

      final roomName = contractData['roomName'] as String? ?? '';

      final tenantIds = List<String>.from(
        contractData['tenantIds'] ?? const [],
      );
      final tenantUserIds = List<String>.from(
        contractData['tenantUserIds'] ?? const [],
      );

      final tenantNames = List<String>.from(
        contractData['tenantNames'] ?? const [],
      );

      final invoice = InvoiceModel(
        id: invoiceId,
        ownerId: ownerId,
        contractId: contract.id,
        propertyId: contractData['propertyId'] as String? ?? '',
        roomId: contractData['roomId'] as String? ?? '',
        tenantIds: tenantIds,
        tenantUserIds: tenantUserIds,
        invoiceCode:
            'HD-$billingYear$monthText-${contract.id.substring(0, contract.id.length > 6 ? 6 : contract.id.length)}',
        propertyName: propertyName,
        roomName: roomName,
        tenantNames: tenantNames,
        billingMonth: billingMonth,
        billingYear: billingYear,
        dueDate: dueDate,
        rentAmount: rentAmount,
        electricityPrevious: electricityPrevious,
        electricityCurrent: electricityCurrent,
        electricityUnitPrice: electricityUnitPrice,
        electricityAmount: electricityAmount,
        waterPrevious: waterPrevious,
        waterCurrent: waterCurrent,
        waterUnitPrice: waterUnitPrice,
        waterAmount: waterAmount,
        serviceItems: normalizedServices,
        serviceAmount: serviceAmount,
        otherDescription: otherDescription.trim(),
        otherAmount: otherAmount,
        totalAmount: totalAmount,
        paidAmount: 0,
        status: InvoiceStatus.unpaid,
        note: note.trim(),
      );

      transaction.set(invoiceReference, invoice.toCreateMap());
    });

    return invoiceId;
  }

  // =====================================================
  // CẬP NHẬT HÓA ĐƠN
  // Chỉ cho phép sửa hóa đơn chưa thanh toán
  // =====================================================

  Future<void> updateInvoice(InvoiceModel invoice) async {
    final ownerId = _ownerId;

    if (invoice.id.trim().isEmpty) {
      throw Exception('ID hóa đơn không hợp lệ.');
    }

    if (invoice.electricityPrevious < 0 ||
        invoice.electricityCurrent < invoice.electricityPrevious ||
        invoice.electricityUnitPrice < 0) {
      throw Exception('Thông tin điện không hợp lệ.');
    }

    if (invoice.waterPrevious < 0 ||
        invoice.waterCurrent < invoice.waterPrevious ||
        invoice.waterUnitPrice < 0) {
      throw Exception('Thông tin nước không hợp lệ.');
    }

    if (invoice.otherAmount < 0) {
      throw Exception('Khoản phát sinh không hợp lệ.');
    }

    if (invoice.serviceItems.length > 30) {
      throw Exception('Mỗi hóa đơn tối đa 30 dịch vụ.');
    }

    final electricityAmount =
        (invoice.electricityUsed * invoice.electricityUnitPrice).round();

    final waterAmount = (invoice.waterUsed * invoice.waterUnitPrice).round();

    final normalizedServices = <InvoiceServiceItem>[];

    for (final item in invoice.serviceItems) {
      if (item.name.trim().isEmpty || item.quantity < 0 || item.unitPrice < 0) {
        throw Exception('Thông tin dịch vụ không hợp lệ.');
      }

      normalizedServices.add(
        InvoiceServiceItem(
          serviceId: item.serviceId,
          name: item.name.trim(),
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          amount: (item.quantity * item.unitPrice).round(),
        ),
      );
    }

    final serviceAmount = normalizedServices.fold<int>(
      0,
      (total, item) => total + item.amount,
    );

    final totalAmount = InvoiceModel.calculateTotal(
      rentAmount: invoice.rentAmount,
      electricityAmount: electricityAmount,
      waterAmount: waterAmount,
      serviceAmount: serviceAmount,
      otherAmount: invoice.otherAmount,
    );

    if (invoice.rentAmount < 0) {
      throw Exception('Tiền phòng không hợp lệ.');
    }

    final reference = _invoices.doc(invoice.id);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        throw Exception('Hóa đơn không tồn tại.');
      }

      final data = snapshot.data();

      if (data == null || data['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền chỉnh sửa hóa đơn này.');
      }

      final paidAmount = (data['paidAmount'] as num?)?.toInt() ?? 0;

      if (paidAmount > 0) {
        throw Exception('Không thể sửa hóa đơn đã có giao dịch thanh toán.');
      }

      if (data['status'] == 'cancelled') {
        throw Exception('Không thể sửa hóa đơn đã hủy.');
      }

      final updatedInvoice = invoice.copyWith(
        electricityAmount: electricityAmount,
        waterAmount: waterAmount,
        serviceItems: normalizedServices,
        serviceAmount: serviceAmount,
        totalAmount: totalAmount,
        paidAmount: 0,
        status: InvoiceStatus.unpaid,
      );

      transaction.update(reference, updatedInvoice.toUpdateMap());
    });
  }

  // =====================================================
  // HỦY HÓA ĐƠN
  // Chỉ cho phép hủy hóa đơn chưa thanh toán
  // =====================================================

  Future<void> cancelInvoice(String invoiceId) async {
    final ownerId = _ownerId;

    if (invoiceId.trim().isEmpty) {
      throw Exception('ID hóa đơn không hợp lệ.');
    }

    final reference = _invoices.doc(invoiceId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        throw Exception('Hóa đơn không tồn tại.');
      }

      final data = snapshot.data();

      if (data == null || data['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền hủy hóa đơn này.');
      }

      if (data['status'] == 'cancelled') {
        throw Exception('Hóa đơn đã được hủy trước đó.');
      }

      final paidAmount = (data['paidAmount'] as num?)?.toInt() ?? 0;

      if (paidAmount > 0) {
        throw Exception('Không thể hủy hóa đơn đã có giao dịch thanh toán.');
      }

      transaction.update(reference, {
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // =====================================================
  // HÀM HỖ TRỢ
  // =====================================================

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);

    return null;
  }
}
