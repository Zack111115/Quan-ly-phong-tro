import 'package:cloud_firestore/cloud_firestore.dart';

enum InvoiceStatus { unpaid, partial, paid, overdue, cancelled }

class InvoiceServiceItem {
  final String serviceId;
  final String name;
  final double quantity;
  final int unitPrice;
  final int amount;

  const InvoiceServiceItem({
    this.serviceId = '',
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.amount,
  });

  factory InvoiceServiceItem.fromMap(Map<String, dynamic> data) {
    return InvoiceServiceItem(
      serviceId: data['serviceId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      quantity: (data['quantity'] as num?)?.toDouble() ?? 0,
      unitPrice: (data['unitPrice'] as num?)?.toInt() ?? 0,
      amount: (data['amount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'serviceId': serviceId,
      'name': name.trim(),
      'quantity': quantity,
      'unitPrice': unitPrice,
      'amount': amount,
    };
  }
}

class InvoiceModel {
  final String id;
  final String ownerId;

  // Liên kết dữ liệu
  final String contractId;
  final String propertyId;
  final String roomId;
  final List<String> tenantIds;
  /// Firebase Auth UID của các tài khoản Tenant đã liên kết.
  final List<String> tenantUserIds;

  // Dữ liệu hiển thị được lưu tại thời điểm lập hóa đơn
  final String invoiceCode;
  final String propertyName;
  final String roomName;
  final List<String> tenantNames;

  // Kỳ hóa đơn
  final int billingMonth;
  final int billingYear;
  final DateTime dueDate;

  // Tiền phòng
  final int rentAmount;

  // Điện
  final double electricityPrevious;
  final double electricityCurrent;
  final int electricityUnitPrice;
  final int electricityAmount;

  // Nước
  final double waterPrevious;
  final double waterCurrent;
  final int waterUnitPrice;
  final int waterAmount;

  // Dịch vụ
  final List<InvoiceServiceItem> serviceItems;
  final int serviceAmount;

  // Khoản phát sinh
  final String otherDescription;
  final int otherAmount;

  // Thanh toán
  final int totalAmount;
  final int paidAmount;

  final InvoiceStatus status;
  final String note;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const InvoiceModel({
    required this.id,
    this.ownerId = '',
    required this.contractId,
    required this.propertyId,
    required this.roomId,
    this.tenantIds = const [],
    this.tenantUserIds = const [],
    required this.invoiceCode,
    required this.propertyName,
    required this.roomName,
    this.tenantNames = const [],
    required this.billingMonth,
    required this.billingYear,
    required this.dueDate,
    this.rentAmount = 0,
    this.electricityPrevious = 0,
    this.electricityCurrent = 0,
    this.electricityUnitPrice = 0,
    this.electricityAmount = 0,
    this.waterPrevious = 0,
    this.waterCurrent = 0,
    this.waterUnitPrice = 0,
    this.waterAmount = 0,
    this.serviceItems = const [],
    this.serviceAmount = 0,
    this.otherDescription = '',
    this.otherAmount = 0,
    this.totalAmount = 0,
    this.paidAmount = 0,
    this.status = InvoiceStatus.unpaid,
    this.note = '',
    this.createdAt,
    this.updatedAt,
  });

  // =====================================================
  // CÁC GIÁ TRỊ TÍNH TOÁN
  // =====================================================

  double get electricityUsed {
    final result = electricityCurrent - electricityPrevious;
    return result < 0 ? 0 : result;
  }

  double get waterUsed {
    final result = waterCurrent - waterPrevious;
    return result < 0 ? 0 : result;
  }

  int get remainingAmount {
    final result = totalAmount - paidAmount;
    return result > 0 ? result : 0;
  }

  bool get isPaid => paidAmount >= totalAmount && totalAmount > 0;

  bool get isCancelled => status == InvoiceStatus.cancelled;

  bool get isOverdue {
    if (isCancelled || isPaid) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);

    return due.isBefore(today);
  }

  InvoiceStatus get displayStatus {
    if (status == InvoiceStatus.cancelled) {
      return InvoiceStatus.cancelled;
    }

    if (isPaid) {
      return InvoiceStatus.paid;
    }

    if (paidAmount > 0) {
      return InvoiceStatus.partial;
    }

    if (isOverdue) {
      return InvoiceStatus.overdue;
    }

    return InvoiceStatus.unpaid;
  }

  // =====================================================
  // TÍNH TỔNG TIỀN
  // =====================================================

  static int calculateTotal({
    required int rentAmount,
    required int electricityAmount,
    required int waterAmount,
    required int serviceAmount,
    required int otherAmount,
  }) {
    return rentAmount +
        electricityAmount +
        waterAmount +
        serviceAmount +
        otherAmount;
  }

  // =====================================================
  // FIRESTORE: ĐỌC DỮ LIỆU
  // =====================================================

  factory InvoiceModel.fromMap(String id, Map<String, dynamic> data) {
    final rawServices = data['serviceItems'];

    return InvoiceModel(
      id: id,
      ownerId: data['ownerId'] as String? ?? '',
      contractId: data['contractId'] as String? ?? '',
      propertyId: data['propertyId'] as String? ?? '',
      roomId: data['roomId'] as String? ?? '',
      tenantIds: List<String>.from(data['tenantIds'] ?? const []),
      tenantUserIds: List<String>.from(data['tenantUserIds'] ?? const []),
      invoiceCode: data['invoiceCode'] as String? ?? '',
      propertyName: data['propertyName'] as String? ?? '',
      roomName: data['roomName'] as String? ?? '',
      tenantNames: List<String>.from(data['tenantNames'] ?? const []),
      billingMonth: (data['billingMonth'] as num?)?.toInt() ?? 1,
      billingYear: (data['billingYear'] as num?)?.toInt() ?? 2000,
      dueDate: _readDate(data['dueDate']) ?? DateTime.now(),
      rentAmount: (data['rentAmount'] as num?)?.toInt() ?? 0,
      electricityPrevious:
          (data['electricityPrevious'] as num?)?.toDouble() ?? 0,
      electricityCurrent: (data['electricityCurrent'] as num?)?.toDouble() ?? 0,
      electricityUnitPrice:
          (data['electricityUnitPrice'] as num?)?.toInt() ?? 0,
      electricityAmount: (data['electricityAmount'] as num?)?.toInt() ?? 0,
      waterPrevious: (data['waterPrevious'] as num?)?.toDouble() ?? 0,
      waterCurrent: (data['waterCurrent'] as num?)?.toDouble() ?? 0,
      waterUnitPrice: (data['waterUnitPrice'] as num?)?.toInt() ?? 0,
      waterAmount: (data['waterAmount'] as num?)?.toInt() ?? 0,
      serviceItems: rawServices is List
          ? rawServices
                .whereType<Map>()
                .map(
                  (item) => InvoiceServiceItem.fromMap(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
      serviceAmount: (data['serviceAmount'] as num?)?.toInt() ?? 0,
      otherDescription: data['otherDescription'] as String? ?? '',
      otherAmount: (data['otherAmount'] as num?)?.toInt() ?? 0,
      totalAmount: (data['totalAmount'] as num?)?.toInt() ?? 0,
      paidAmount: (data['paidAmount'] as num?)?.toInt() ?? 0,
      status: _readStatus(data['status']),
      note: data['note'] as String? ?? '',
      createdAt: _readDate(data['createdAt']),
      updatedAt: _readDate(data['updatedAt']),
    );
  }

  // =====================================================
  // FIRESTORE: TẠO HÓA ĐƠN
  // =====================================================

  Map<String, dynamic> toCreateMap() {
    return {
      'ownerId': ownerId,
      'contractId': contractId,
      'propertyId': propertyId,
      'roomId': roomId,
      'tenantIds': tenantIds,
      'tenantUserIds': tenantUserIds,
      'invoiceCode': invoiceCode,
      'propertyName': propertyName,
      'roomName': roomName,
      'tenantNames': tenantNames,
      'billingMonth': billingMonth,
      'billingYear': billingYear,
      'dueDate': Timestamp.fromDate(dueDate),
      'rentAmount': rentAmount,
      'electricityPrevious': electricityPrevious,
      'electricityCurrent': electricityCurrent,
      'electricityUnitPrice': electricityUnitPrice,
      'electricityAmount': electricityAmount,
      'waterPrevious': waterPrevious,
      'waterCurrent': waterCurrent,
      'waterUnitPrice': waterUnitPrice,
      'waterAmount': waterAmount,
      'serviceItems': serviceItems.map((item) => item.toMap()).toList(),
      'serviceAmount': serviceAmount,
      'otherDescription': otherDescription.trim(),
      'otherAmount': otherAmount,
      'totalAmount': totalAmount,
      'paidAmount': 0,
      'status': 'unpaid',
      'note': note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // =====================================================
  // FIRESTORE: CẬP NHẬT THÔNG TIN HÓA ĐƠN
  // =====================================================

  Map<String, dynamic> toUpdateMap() {
    return {
      'dueDate': Timestamp.fromDate(dueDate),
      'rentAmount': rentAmount,
      'electricityPrevious': electricityPrevious,
      'electricityCurrent': electricityCurrent,
      'electricityUnitPrice': electricityUnitPrice,
      'electricityAmount': electricityAmount,
      'waterPrevious': waterPrevious,
      'waterCurrent': waterCurrent,
      'waterUnitPrice': waterUnitPrice,
      'waterAmount': waterAmount,
      'serviceItems': serviceItems.map((item) => item.toMap()).toList(),
      'serviceAmount': serviceAmount,
      'otherDescription': otherDescription.trim(),
      'otherAmount': otherAmount,
      'totalAmount': totalAmount,
      'note': note.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // =====================================================
  // COPY WITH
  // =====================================================

  InvoiceModel copyWith({
    String? id,
    String? ownerId,
    String? contractId,
    String? propertyId,
    String? roomId,
    List<String>? tenantIds,
    List<String>? tenantUserIds,
    String? invoiceCode,
    String? propertyName,
    String? roomName,
    List<String>? tenantNames,
    int? billingMonth,
    int? billingYear,
    DateTime? dueDate,
    int? rentAmount,
    double? electricityPrevious,
    double? electricityCurrent,
    int? electricityUnitPrice,
    int? electricityAmount,
    double? waterPrevious,
    double? waterCurrent,
    int? waterUnitPrice,
    int? waterAmount,
    List<InvoiceServiceItem>? serviceItems,
    int? serviceAmount,
    String? otherDescription,
    int? otherAmount,
    int? totalAmount,
    int? paidAmount,
    InvoiceStatus? status,
    String? note,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return InvoiceModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      contractId: contractId ?? this.contractId,
      propertyId: propertyId ?? this.propertyId,
      roomId: roomId ?? this.roomId,
      tenantIds: tenantIds ?? this.tenantIds,
      tenantUserIds: tenantUserIds ?? this.tenantUserIds,
      invoiceCode: invoiceCode ?? this.invoiceCode,
      propertyName: propertyName ?? this.propertyName,
      roomName: roomName ?? this.roomName,
      tenantNames: tenantNames ?? this.tenantNames,
      billingMonth: billingMonth ?? this.billingMonth,
      billingYear: billingYear ?? this.billingYear,
      dueDate: dueDate ?? this.dueDate,
      rentAmount: rentAmount ?? this.rentAmount,
      electricityPrevious: electricityPrevious ?? this.electricityPrevious,
      electricityCurrent: electricityCurrent ?? this.electricityCurrent,
      electricityUnitPrice: electricityUnitPrice ?? this.electricityUnitPrice,
      electricityAmount: electricityAmount ?? this.electricityAmount,
      waterPrevious: waterPrevious ?? this.waterPrevious,
      waterCurrent: waterCurrent ?? this.waterCurrent,
      waterUnitPrice: waterUnitPrice ?? this.waterUnitPrice,
      waterAmount: waterAmount ?? this.waterAmount,
      serviceItems: serviceItems ?? this.serviceItems,
      serviceAmount: serviceAmount ?? this.serviceAmount,
      otherDescription: otherDescription ?? this.otherDescription,
      otherAmount: otherAmount ?? this.otherAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      status: status ?? this.status,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // =====================================================
  // HÀM HỖ TRỢ
  // =====================================================

  static DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static InvoiceStatus _readStatus(dynamic value) {
    switch (value) {
      case 'unpaid':
        return InvoiceStatus.unpaid;
      case 'partial':
        return InvoiceStatus.partial;
      case 'paid':
        return InvoiceStatus.paid;
      case 'overdue':
        return InvoiceStatus.overdue;
      case 'cancelled':
        return InvoiceStatus.cancelled;
      default:
        return InvoiceStatus.unpaid;
    }
  }

  static String statusToString(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.unpaid:
        return 'unpaid';
      case InvoiceStatus.partial:
        return 'partial';
      case InvoiceStatus.paid:
        return 'paid';
      case InvoiceStatus.overdue:
        return 'overdue';
      case InvoiceStatus.cancelled:
        return 'cancelled';
    }
  }
}
