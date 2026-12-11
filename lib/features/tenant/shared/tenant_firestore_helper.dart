import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/tenants/models/tenant_model.dart';

/// Tiện ích truy vấn Firestore dùng chung cho tài khoản Người thuê.
class TenantFirestoreHelper {
  TenantFirestoreHelper._();

  /// Theo dõi các hồ sơ Tenant đang hoạt động được liên kết với user hiện tại.
  /// Ưu tiên sắp xếp hồ sơ đã được gán phòng lên đầu.
  static Stream<List<TenantModel>> watchLinkedTenants({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  }) {
    final user = auth.currentUser;
    if (user == null) {
      return Stream.error(Exception('Bạn chưa đăng nhập.'));
    }

    return firestore
        .collection('tenants')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
          final linked = snapshot.docs
              .map((doc) => TenantModel.fromMap(doc.id, doc.data()))
              .where((tenant) => tenant.isActive && tenant.hasAccount)
              .toList();

          linked.sort((a, b) {
            if (a.hasRoom == b.hasRoom) return 0;
            return a.hasRoom ? -1 : 1;
          });

          return linked;
        });
  }

  /// Theo dõi một collection mà tài liệu có chứa `tenantIds` khớp với danh sách
  /// hồ sơ người thuê đã liên kết của user hiện tại.
  static Stream<List<T>> watchByLinkedTenantIds<T>({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
    required String collectionName,
    required T Function(String id, Map<String, dynamic> data) fromMap,
    int Function(T a, T b)? sortBy,
  }) {
    final user = auth.currentUser;
    if (user == null) {
      return Stream.error(Exception('Bạn chưa đăng nhập.'));
    }

    // tenantUserIds là danh sách Firebase UID được sao chép từ hợp đồng.
    // Query này tương thích với Firestore Rules vì điều kiện UID nằm ngay
    // trên document, không cần Rules truy vấn ngược collection tenants.
    return firestore
        .collection(collectionName)
        .where('tenantUserIds', arrayContains: user.uid)
        .snapshots()
        .map((snapshot) {
          final result = snapshot.docs
              .map((doc) => fromMap(doc.id, doc.data()))
              .toList();
          if (sortBy != null) result.sort(sortBy);
          return result;
        });
  }

  /// Đọc một document an toàn; trả về null nếu không tồn tại hoặc không có quyền đọc.
  static Future<Map<String, dynamic>?> readDocSafely(
    DocumentReference<Map<String, dynamic>> reference,
  ) async {
    try {
      final snapshot = await reference.get();
      if (!snapshot.exists) return null;
      return snapshot.data();
    } catch (error) {
      debugPrint('Tenant readDocSafely(${reference.path}) skipped: $error');
      return null;
    }
  }
}
