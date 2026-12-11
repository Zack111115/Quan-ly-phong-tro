import 'package:cloud_firestore/cloud_firestore.dart';

class PropertyModel {
  final String id;
  final String ownerId;
  final String name;
  final String address;
  final int totalRooms;
  final int occupiedRooms;
  final int referenceRent;
  final String bankName;
  final String bankAccountName;
  final String bankAccountNumber;

  // Ngày tạo luôn có giá trị, không còn nullable.
  final DateTime createdAt;

  final DateTime? updatedAt;

  PropertyModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.address,
    required this.totalRooms,
    required this.occupiedRooms,
    required this.referenceRent,
    this.bankName = '',
    this.bankAccountName = '',
    this.bankAccountNumber = '',
    DateTime? createdAt,
    this.updatedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  // Số phòng còn trống.
  int get availableRooms {
    final result = totalRooms - occupiedRooms;
    return result < 0 ? 0 : result;
  }

  // Đọc dữ liệu từ Firestore Map.
  factory PropertyModel.fromMap(String id, Map<String, dynamic> data) {
    return PropertyModel(
      id: id,
      ownerId: data['ownerId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      address: data['address'] as String? ?? '',
      totalRooms: (data['totalRooms'] as num?)?.toInt() ?? 0,
      occupiedRooms: (data['occupiedRooms'] as num?)?.toInt() ?? 0,
      referenceRent: (data['referenceRent'] as num?)?.toInt() ?? 0,
      bankName: data['bankName'] as String? ?? '',
      bankAccountName: data['bankAccountName'] as String? ?? '',
      bankAccountNumber: data['bankAccountNumber'] as String? ?? '',
      createdAt: _readDate(data['createdAt']) ?? DateTime.now(),
      updatedAt: _readDate(data['updatedAt']),
    );
  }

  // Giữ tương thích với nơi đang sử dụng fromDocument.
  factory PropertyModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    return PropertyModel.fromMap(
      document.id,
      document.data() ?? <String, dynamic>{},
    );
  }

  // Dữ liệu khi tạo nhà trọ.
  Map<String, dynamic> toCreateMap() {
    return {
      'ownerId': ownerId,
      'name': name.trim(),
      'address': address.trim(),
      'totalRooms': totalRooms,
      'occupiedRooms': occupiedRooms,
      'referenceRent': referenceRent,
      'bankName': bankName.trim(),
      'bankAccountName': bankAccountName.trim(),
      'bankAccountNumber': bankAccountNumber.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Dữ liệu khi cập nhật nhà trọ.
  Map<String, dynamic> toUpdateMap() {
    return {
      'name': name.trim(),
      'address': address.trim(),
      'totalRooms': totalRooms,
      'referenceRent': referenceRent,
      'bankName': bankName.trim(),
      'bankAccountName': bankAccountName.trim(),
      'bankAccountNumber': bankAccountNumber.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Chuyển dữ liệu ngày giờ từ Firestore.
  static DateTime? _readDate(dynamic value) {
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
}
