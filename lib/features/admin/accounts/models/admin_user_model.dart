import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:roomease/features/auth/models/user_model.dart';

class AdminUserModel {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final String status;
  final String? avatarUrl;
  final String? ownerId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AdminUserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
    this.avatarUrl,
    this.ownerId,
    this.createdAt,
    this.updatedAt,
  });

  // Chuyển dữ liệu Firestore thành Model.
  factory AdminUserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return AdminUserModel(
      uid: (map['uid']?.toString().trim().isNotEmpty ?? false)
          ? map['uid'].toString().trim()
          : documentId,
      fullName: map['fullName']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      role: map['role']?.toString() ?? '',
      status: map['status']?.toString() ?? 'active',
      avatarUrl: map['avatarUrl']?.toString(),
      ownerId: map['ownerId']?.toString(),
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  factory AdminUserModel.fromUserModel(UserModel user) {
    return AdminUserModel(
      uid: user.uid,
      fullName: user.fullName,
      email: user.email,
      phone: user.phone,
      role: user.role,
      status: user.status,
      avatarUrl: user.avatarUrl,
      ownerId: user.ownerId,
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    );
  }

  UserModel toUserModel() {
    return UserModel(
      uid: uid,
      fullName: fullName,
      email: email,
      phone: phone,
      role: role,
      status: status,
      avatarUrl: avatarUrl,
      ownerId: ownerId,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  // Xử lý Timestamp từ Firestore.
  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }

  bool get isOwner => role == 'owner';

  bool get isTenant => role == 'tenant';

  bool get isAdmin => role == 'admin';

  bool get isActive => status == 'active';

  bool get isInactive => status == 'inactive';

  bool get isPending => status == 'pending';

  String get roleName => localizedRoleName(true);

  String localizedRoleName(bool isVi) {
    switch (role) {
      case 'owner':
        return isVi ? 'Chủ trọ' : 'Owner';
      case 'tenant':
        return isVi ? 'Người thuê' : 'Tenant';
      case 'admin':
        return isVi ? 'Quản trị viên' : 'Admin';
      default:
        return isVi ? 'Không xác định' : 'Unknown';
    }
  }

  String get statusName => localizedStatusName(true);

  String localizedStatusName(bool isVi) {
    switch (status) {
      case 'active':
        return isVi ? 'Đang hoạt động' : 'Active';
      case 'inactive':
        return isVi ? 'Đã khóa' : 'Inactive';
      case 'pending':
        return isVi ? 'Chờ duyệt' : 'Pending';
      default:
        return isVi ? 'Không xác định' : 'Unknown';
    }
  }
}
