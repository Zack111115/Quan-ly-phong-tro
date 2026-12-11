import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  // Firebase Authentication UID
  final String uid;

  // Thông tin cá nhân
  final String fullName;
  final String email;
  final String phone;

  // Phân quyền: admin, owner, tenant
  final String role;

  // Trạng thái tài khoản: active, inactive, pending
  final String status;

  // Đường dẫn ảnh đại diện (tạm thời có thể null)
  final String? avatarUrl;

  // UID chủ trọ quản lý người thuê (nếu là tenant)
  final String? ownerId;

  // Thời gian tạo và cập nhật tài khoản
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.phone = '',
    required this.role,
    this.status = 'active',
    this.avatarUrl,
    this.ownerId,
    this.createdAt,
    this.updatedAt,
  });

  // Chuyển dữ liệu từ Firestore thành UserModel
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      role: map['role'] as String? ?? 'tenant',
      status: map['status'] as String? ?? 'pending',
      avatarUrl: map['avatarUrl'] as String?,
      ownerId: map['ownerId'] as String?,
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
    );
  }

  // Chuyển UserModel thành Map để lưu Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'role': role,
      'status': status,
      'avatarUrl': avatarUrl,
      'ownerId': ownerId,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  // Chuyển Timestamp hoặc DateTime thành DateTime
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) {
      return null;
    }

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

  // Tạo bản sao UserModel với các thông tin được cập nhật
  UserModel copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? phone,
    String? role,
    String? status,
    String? avatarUrl,
    String? ownerId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      status: status ?? this.status,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      ownerId: ownerId ?? this.ownerId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Kiểm tra vai trò
  bool get isAdmin => role == 'admin';

  bool get isOwner => role == 'owner';

  bool get isTenant => role == 'tenant';

  // Kiểm tra trạng thái tài khoản
  bool get isActive => status == 'active';
}
