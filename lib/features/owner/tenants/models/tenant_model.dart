import 'package:cloud_firestore/cloud_firestore.dart';

class TenantModel {
  final String id;
  final String ownerId;
  final String propertyId;
  final String? roomId;
  final String? userId;

  final String fullName;
  final String phone;
  final String email;
  final String identityNumber;
  final String address;
  final String emergencyContact;
  final String emergencyPhone;

  final String status;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TenantModel({
    required this.id,
    required this.ownerId,
    required this.propertyId,
    this.roomId,
    this.userId,
    required this.fullName,
    required this.phone,
    this.email = '',
    this.identityNumber = '',
    this.address = '',
    this.emergencyContact = '',
    this.emergencyPhone = '',
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory TenantModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime? readDate(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      }

      if (value is DateTime) {
        return value;
      }

      return null;
    }

    return TenantModel(
      id: id,
      ownerId: map['ownerId'] as String? ?? '',
      propertyId: map['propertyId'] as String? ?? '',
      roomId: map['roomId'] as String?,
      userId: map['userId'] as String?,
      fullName: map['fullName'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      email: map['email'] as String? ?? '',
      identityNumber: map['identityNumber'] as String? ?? '',
      address: map['address'] as String? ?? '',
      emergencyContact: map['emergencyContact'] as String? ?? '',
      emergencyPhone: map['emergencyPhone'] as String? ?? '',
      status: map['status'] as String? ?? 'active',
      createdAt: readDate(map['createdAt']),
      updatedAt: readDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'ownerId': ownerId,
      'propertyId': propertyId,
      'roomId': roomId,
      'userId': userId,
      'fullName': fullName.trim(),
      'phone': phone.trim(),
      'email': email.trim().toLowerCase(),
      'identityNumber': identityNumber.trim(),
      'address': address.trim(),
      'emergencyContact': emergencyContact.trim(),
      'emergencyPhone': emergencyPhone.trim(),
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'propertyId': propertyId,
      'roomId': roomId,
      'fullName': fullName.trim(),
      'phone': phone.trim(),
      'email': email.trim().toLowerCase(),
      'identityNumber': identityNumber.trim(),
      'address': address.trim(),
      'emergencyContact': emergencyContact.trim(),
      'emergencyPhone': emergencyPhone.trim(),
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  bool get isActive => status == 'active';

  bool get hasAccount => userId != null && userId!.isNotEmpty;

  bool get hasRoom => roomId != null && roomId!.isNotEmpty;

  TenantModel copyWith({
    String? propertyId,
    String? roomId,
    bool clearRoomId = false,
    String? userId,
    bool clearUserId = false,
    String? fullName,
    String? phone,
    String? email,
    String? identityNumber,
    String? address,
    String? emergencyContact,
    String? emergencyPhone,
    String? status,
    DateTime? updatedAt,
  }) {
    return TenantModel(
      id: id,
      ownerId: ownerId,
      propertyId: propertyId ?? this.propertyId,
      roomId: clearRoomId ? null : roomId ?? this.roomId,
      userId: clearUserId ? null : userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      identityNumber: identityNumber ?? this.identityNumber,
      address: address ?? this.address,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      emergencyPhone: emergencyPhone ?? this.emergencyPhone,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
