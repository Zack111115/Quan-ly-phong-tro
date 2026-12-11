import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/admin/accounts/models/admin_user_model.dart';

/// Tóm tắt hoạt động liên kết của một tài khoản trên hệ thống.
class AdminUserActivitySummary {
  final int primaryCount;
  final int secondaryCount;
  final int tertiaryCount;

  const AdminUserActivitySummary({
    this.primaryCount = 0,
    this.secondaryCount = 0,
    this.tertiaryCount = 0,
  });
}

class AdminUserRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AdminUserRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  String? get currentAdminUid => _auth.currentUser?.uid;

  /// Theo dõi toàn bộ tài khoản trên hệ thống (Owner, Tenant, Admin).
  Stream<List<AdminUserModel>> watchUsers() {
    return _users.snapshots().map((snapshot) {
      final danhSach = snapshot.docs.map((doc) {
        return AdminUserModel.fromMap(doc.data(), doc.id);
      }).toList();

      // Sắp xếp tài khoản mới nhất lên đầu, sau đó theo tên.
      danhSach.sort((a, b) {
        final ngayA = a.createdAt;
        final ngayB = b.createdAt;

        if (ngayA != null && ngayB != null) {
          final cmp = ngayB.compareTo(ngayA);
          if (cmp != 0) return cmp;
        } else if (ngayA != null) {
          return -1;
        } else if (ngayB != null) {
          return 1;
        }

        return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
      });

      return danhSach;
    });
  }

  /// Lấy thông tin một tài khoản theo UID.
  Future<AdminUserModel?> getUserById(String uid) async {
    final document = await _users.doc(uid).get();

    if (!document.exists) {
      return null;
    }

    final data = document.data();

    if (data == null) {
      return null;
    }

    return AdminUserModel.fromMap(data, document.id);
  }

  /// Cập nhật trạng thái tài khoản (`active`, `inactive`, `pending`) theo firestore.rules.
  Future<void> setUserStatus({
    required String uid,
    required String status,
  }) async {
    if (uid == _auth.currentUser?.uid) {
      throw Exception('Không thể thay đổi trạng thái tài khoản admin đang đăng nhập.');
    }
    if (!['active', 'inactive', 'pending'].contains(status)) {
      throw Exception('Trạng thái tài khoản không hợp lệ.');
    }
    await _users.doc(uid).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Lấy số liệu tóm tắt liên kết theo vai trò (Chủ trọ / Người thuê).
  Future<AdminUserActivitySummary> getUserActivitySummary(
    AdminUserModel user,
  ) async {
    if (user.isOwner) {
      final results = await Future.wait([
        _firestore
            .collection('properties')
            .where('ownerId', isEqualTo: user.uid)
            .count()
            .get(),
        _firestore
            .collection('rooms')
            .where('ownerId', isEqualTo: user.uid)
            .count()
            .get(),
        _firestore
            .collection('contracts')
            .where('ownerId', isEqualTo: user.uid)
            .count()
            .get(),
      ]);
      return AdminUserActivitySummary(
        primaryCount: results[0].count ?? 0,
        secondaryCount: results[1].count ?? 0,
        tertiaryCount: results[2].count ?? 0,
      );
    }

    if (user.isTenant) {
      final results = await Future.wait([
        _firestore
            .collection('contracts')
            .where('tenantUserIds', arrayContains: user.uid)
            .count()
            .get(),
        _firestore
            .collection('invoices')
            .where('tenantUserIds', arrayContains: user.uid)
            .count()
            .get(),
        _firestore
            .collection('payments')
            .where('tenantUserIds', arrayContains: user.uid)
            .count()
            .get(),
      ]);
      return AdminUserActivitySummary(
        primaryCount: results[0].count ?? 0,
        secondaryCount: results[1].count ?? 0,
        tertiaryCount: results[2].count ?? 0,
      );
    }

    return const AdminUserActivitySummary();
  }
}
