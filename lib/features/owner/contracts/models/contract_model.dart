import 'package:cloud_firestore/cloud_firestore.dart';

enum ContractStatus { active, expiring, expired, terminated }

class ContractModel {
  final String id;
  final String ownerId;

  final String propertyId;
  final String roomId;
  final List<String> tenantIds;
  /// Firebase Auth UID của các tài khoản Tenant đã liên kết.
  final List<String> tenantUserIds;

  // Dữ liệu hiển thị
  final String contractCode;
  final String propertyName;
  final String roomName;
  final List<String> tenantNames;

  final DateTime startDate;
  final DateTime endDate;

  final int monthlyRent;
  final int deposit;
  final int paymentDay;

  final String note;
  final ContractStatus status;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ContractModel({
    required this.id,
    this.ownerId = '',
    this.propertyId = '',
    this.roomId = '',
    this.tenantIds = const [],
    this.tenantUserIds = const [],
    required this.contractCode,
    required this.propertyName,
    required this.roomName,
    required this.tenantNames,
    required this.startDate,
    required this.endDate,
    required this.monthlyRent,
    required this.deposit,
    required this.paymentDay,
    this.note = '',
    this.status = ContractStatus.active,
    this.createdAt,
    this.updatedAt,
  });

  bool get isLive =>
      status == ContractStatus.active || status == ContractStatus.expiring;

  // Trạng thái hiển thị được tính theo ngày hiện tại.
  // Hợp đồng đã hết hạn vẫn cần được xử lý giải phóng phòng
  // bằng nghiệp vụ riêng, không chỉ thay đổi trạng thái hiển thị.
  ContractStatus get displayStatus {
    if (status == ContractStatus.terminated) {
      return ContractStatus.terminated;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);

    if (end.isBefore(today)) {
      return ContractStatus.expired;
    }

    if (end.difference(today).inDays <= 30) {
      return ContractStatus.expiring;
    }

    return ContractStatus.active;
  }

  factory ContractModel.fromMap(String id, Map<String, dynamic> data) {
    return ContractModel(
      id: id,
      ownerId: data['ownerId'] as String? ?? '',
      propertyId: data['propertyId'] as String? ?? '',
      roomId: data['roomId'] as String? ?? '',
      tenantIds: List<String>.from(data['tenantIds'] ?? const []),
      tenantUserIds: List<String>.from(data['tenantUserIds'] ?? const []),
      contractCode: data['contractCode'] as String? ?? '',
      propertyName: data['propertyName'] as String? ?? '',
      roomName: data['roomName'] as String? ?? '',
      tenantNames: List<String>.from(data['tenantNames'] ?? const []),
      startDate: _readDate(data['startDate']) ?? DateTime.now(),
      endDate: _readDate(data['endDate']) ?? DateTime.now(),
      monthlyRent: (data['monthlyRent'] as num?)?.toInt() ?? 0,
      deposit: (data['deposit'] as num?)?.toInt() ?? 0,
      paymentDay: (data['paymentDay'] as num?)?.toInt() ?? 5,
      note: data['note'] as String? ?? '',
      status: _readStatus(data['status']),
      createdAt: _readDate(data['createdAt']),
      updatedAt: _readDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'ownerId': ownerId,
      'propertyId': propertyId,
      'roomId': roomId,
      'tenantIds': tenantIds,
      'tenantUserIds': tenantUserIds,
      'contractCode': contractCode,
      'propertyName': propertyName,
      'roomName': roomName,
      'tenantNames': tenantNames,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'monthlyRent': monthlyRent,
      'deposit': deposit,
      'paymentDay': paymentDay,
      'note': note.trim(),
      'status': _statusToString(status),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'monthlyRent': monthlyRent,
      'deposit': deposit,
      'paymentDay': paymentDay,
      'note': note.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  ContractModel copyWith({
    String? id,
    String? ownerId,
    String? propertyId,
    String? roomId,
    List<String>? tenantIds,
    List<String>? tenantUserIds,
    String? contractCode,
    String? propertyName,
    String? roomName,
    List<String>? tenantNames,
    DateTime? startDate,
    DateTime? endDate,
    int? monthlyRent,
    int? deposit,
    int? paymentDay,
    String? note,
    ContractStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ContractModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      propertyId: propertyId ?? this.propertyId,
      roomId: roomId ?? this.roomId,
      tenantIds: tenantIds ?? this.tenantIds,
      tenantUserIds: tenantUserIds ?? this.tenantUserIds,
      contractCode: contractCode ?? this.contractCode,
      propertyName: propertyName ?? this.propertyName,
      roomName: roomName ?? this.roomName,
      tenantNames: tenantNames ?? this.tenantNames,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      deposit: deposit ?? this.deposit,
      paymentDay: paymentDay ?? this.paymentDay,
      note: note ?? this.note,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static ContractStatus _readStatus(dynamic value) {
    switch (value) {
      case 'active':
        return ContractStatus.active;
      case 'expiring':
        return ContractStatus.expiring;
      case 'expired':
        return ContractStatus.expired;
      case 'terminated':
        return ContractStatus.terminated;
      default:
        return ContractStatus.active;
    }
  }

  static String _statusToString(ContractStatus status) {
    switch (status) {
      case ContractStatus.active:
        return 'active';
      case ContractStatus.expiring:
        return 'expiring';
      case ContractStatus.expired:
        return 'expired';
      case ContractStatus.terminated:
        return 'terminated';
    }
  }
}
