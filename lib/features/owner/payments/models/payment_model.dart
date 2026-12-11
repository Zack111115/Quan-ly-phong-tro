import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentMethod { cash, bankTransfer }

enum PaymentStatus { pending, confirmed, rejected }

class PaymentModel {
  final String id;

  // Liên kết dữ liệu
  final String ownerId;
  final String invoiceId;
  final String contractId;
  final List<String> tenantIds;
  /// Firebase Auth UID của các tài khoản Tenant đã liên kết.
  final List<String> tenantUserIds;

  // Thông tin hiển thị
  final String invoiceCode;
  final String propertyName;
  final String roomName;
  final List<String> tenantNames;

  // Thông tin thanh toán
  final int amount;
  final PaymentMethod method;
  final PaymentStatus status;

  // Thông tin giao dịch
  final String transactionCode;
  final String note;

  // Người tạo và xác nhận
  final String createdBy;
  final String? confirmedBy;

  // Thời gian
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? confirmedAt;

  const PaymentModel({
    required this.id,
    required this.ownerId,
    required this.invoiceId,
    required this.contractId,
    required this.tenantIds,
    this.tenantUserIds = const [],
    required this.invoiceCode,
    required this.propertyName,
    required this.roomName,
    required this.tenantNames,
    required this.amount,
    required this.method,
    required this.status,
    this.transactionCode = '',
    this.note = '',
    required this.createdBy,
    this.confirmedBy,
    this.createdAt,
    this.updatedAt,
    this.confirmedAt,
  });

  // =====================================================
  // CHUYỂN FIRESTORE MAP THÀNH PAYMENT MODEL
  // =====================================================

  factory PaymentModel.fromMap(String id, Map<String, dynamic> map) {
    return PaymentModel(
      id: id,
      ownerId: map['ownerId'] as String? ?? '',
      invoiceId: map['invoiceId'] as String? ?? '',
      contractId: map['contractId'] as String? ?? '',

      tenantIds: List<String>.from(map['tenantIds'] ?? []),
      tenantUserIds: List<String>.from(map['tenantUserIds'] ?? []),

      invoiceCode: map['invoiceCode'] as String? ?? '',
      propertyName: map['propertyName'] as String? ?? '',
      roomName: map['roomName'] as String? ?? '',

      tenantNames: List<String>.from(map['tenantNames'] ?? []),

      amount: (map['amount'] as num?)?.toInt() ?? 0,

      method: _parseMethod(map['method']),
      status: _parseStatus(map['status']),

      transactionCode: map['transactionCode'] as String? ?? '',

      note: map['note'] as String? ?? '',

      createdBy: map['createdBy'] as String? ?? '',
      confirmedBy: map['confirmedBy'] as String?,

      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      confirmedAt: _parseDate(map['confirmedAt']),
    );
  }

  // =====================================================
  // CHUYỂN FIRESTORE DOCUMENT THÀNH PAYMENT MODEL
  // =====================================================

  factory PaymentModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    return PaymentModel.fromMap(
      document.id,
      document.data() ?? <String, dynamic>{},
    );
  }

  // =====================================================
  // CHUYỂN PAYMENT MODEL THÀNH MAP ĐỂ TẠO MỚI
  // =====================================================

  Map<String, dynamic> toCreateMap() {
    return {
      'ownerId': ownerId,
      'invoiceId': invoiceId,
      'contractId': contractId,
      'tenantIds': tenantIds,
      'tenantUserIds': tenantUserIds,

      'invoiceCode': invoiceCode,
      'propertyName': propertyName,
      'roomName': roomName,
      'tenantNames': tenantNames,

      'amount': amount,
      'method': method.value,
      'status': PaymentStatus.pending.value,

      'transactionCode': transactionCode.trim(),
      'note': note.trim(),

      'createdBy': createdBy,
      'confirmedBy': null,

      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'confirmedAt': null,
    };
  }

  // =====================================================
  // CHUYỂN PAYMENT MODEL THÀNH MAP ĐỂ CẬP NHẬT
  // =====================================================

  Map<String, dynamic> toUpdateMap() {
    return {
      'transactionCode': transactionCode.trim(),
      'note': note.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // =====================================================
  // PARSE METHOD
  // =====================================================

  static PaymentMethod _parseMethod(dynamic value) {
    switch (value) {
      case 'cash':
        return PaymentMethod.cash;

      case 'bank_transfer':
        return PaymentMethod.bankTransfer;

      default:
        return PaymentMethod.cash;
    }
  }

  // =====================================================
  // PARSE STATUS
  // =====================================================

  static PaymentStatus _parseStatus(dynamic value) {
    switch (value) {
      case 'pending':
        return PaymentStatus.pending;

      case 'confirmed':
        return PaymentStatus.confirmed;

      case 'rejected':
        return PaymentStatus.rejected;

      default:
        return PaymentStatus.pending;
    }
  }

  // =====================================================
  // PARSE DATE
  // =====================================================

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  // =====================================================
  // GETTERS
  // =====================================================

  bool get isPending => status == PaymentStatus.pending;

  bool get isConfirmed => status == PaymentStatus.confirmed;

  bool get isRejected => status == PaymentStatus.rejected;

  bool get isCash => method == PaymentMethod.cash;

  bool get isBankTransfer => method == PaymentMethod.bankTransfer;

  String get displayStatus {
    switch (status) {
      case PaymentStatus.pending:
        return 'Chờ xác nhận';

      case PaymentStatus.confirmed:
        return 'Đã xác nhận';

      case PaymentStatus.rejected:
        return 'Bị từ chối';
    }
  }

  String get displayMethod {
    switch (method) {
      case PaymentMethod.cash:
        return 'Tiền mặt';

      case PaymentMethod.bankTransfer:
        return 'Chuyển khoản';
    }
  }

  // =====================================================
  // COPY WITH
  // =====================================================

  PaymentModel copyWith({
    String? id,
    String? ownerId,
    String? invoiceId,
    String? contractId,
    List<String>? tenantIds,
    List<String>? tenantUserIds,
    String? invoiceCode,
    String? propertyName,
    String? roomName,
    List<String>? tenantNames,
    int? amount,
    PaymentMethod? method,
    PaymentStatus? status,
    String? transactionCode,
    String? note,
    String? createdBy,
    String? confirmedBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? confirmedAt,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      invoiceId: invoiceId ?? this.invoiceId,
      contractId: contractId ?? this.contractId,
      tenantIds: tenantIds ?? this.tenantIds,
      tenantUserIds: tenantUserIds ?? this.tenantUserIds,
      invoiceCode: invoiceCode ?? this.invoiceCode,
      propertyName: propertyName ?? this.propertyName,
      roomName: roomName ?? this.roomName,
      tenantNames: tenantNames ?? this.tenantNames,
      amount: amount ?? this.amount,
      method: method ?? this.method,
      status: status ?? this.status,
      transactionCode: transactionCode ?? this.transactionCode,
      note: note ?? this.note,
      createdBy: createdBy ?? this.createdBy,
      confirmedBy: confirmedBy ?? this.confirmedBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
    );
  }
}

// =======================================================
// ENUM EXTENSIONS
// =======================================================

extension PaymentMethodExtension on PaymentMethod {
  String get value {
    switch (this) {
      case PaymentMethod.cash:
        return 'cash';

      case PaymentMethod.bankTransfer:
        return 'bank_transfer';
    }
  }
}

extension PaymentStatusExtension on PaymentStatus {
  String get value {
    switch (this) {
      case PaymentStatus.pending:
        return 'pending';

      case PaymentStatus.confirmed:
        return 'confirmed';

      case PaymentStatus.rejected:
        return 'rejected';
    }
  }
}
