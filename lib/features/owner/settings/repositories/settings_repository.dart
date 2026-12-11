import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:roomease/features/owner/settings/models/settings_model.dart';

class SettingsRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  SettingsRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  // =====================================================
  // LẤY THÔNG TIN TÀI KHOẢN
  // =====================================================

  SettingsModel getCurrentAccount() {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Bạn chưa đăng nhập.');
    }

    return SettingsModel(
      uid: user.uid,
      email: user.email ?? 'Chưa cập nhật email',
      displayName: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Chủ trọ RoomEase',
    );
  }

  // =====================================================
  // ĐỔI MẬT KHẨU
  // =====================================================

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Phiên đăng nhập đã hết hạn.');
    }

    final email = user.email;

    if (email == null || email.isEmpty) {
      throw Exception('Tài khoản không sử dụng email và mật khẩu.');
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );

    // Xác thực lại bằng mật khẩu hiện tại.
    await user.reauthenticateWithCredential(credential);

    // Cập nhật mật khẩu mới.
    await user.updatePassword(newPassword);

    // Làm mới thông tin người dùng.
    await user.reload();
  }

  // =====================================================
  // XÓA TÀI KHOẢN
  // =====================================================

  Future<void> deleteAccount({required String password}) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Phiên đăng nhập đã hết hạn.');
    }

    final email = user.email;
    if (email == null || email.isEmpty) {
      throw Exception('Tài khoản không sử dụng email và mật khẩu.');
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );

    await user.reauthenticateWithCredential(credential);

    await _deleteOwnerData(user.uid);
    await _firestore.collection('users').doc(user.uid).delete();
    await user.delete();
  }

  Future<void> _deleteOwnerData(String uid) async {
    const collections = [
      'properties',
      'rooms',
      'tenants',
      'contracts',
      'invoices',
      'payments',
      'roomViewingRequests',
      'propertyServices',
      'tenant_owner_links',
    ];

    for (final collectionName in collections) {
      final snapshot = await _firestore
          .collection(collectionName)
          .where('ownerId', isEqualTo: uid)
          .get();

      WriteBatch? batch;
      var operations = 0;

      for (final document in snapshot.docs) {
        batch ??= _firestore.batch();
        batch.delete(document.reference);
        operations++;

        if (operations == 450) {
          await batch.commit();
          batch = null;
          operations = 0;
        }
      }

      if (batch != null) {
        await batch.commit();
      }
    }
  }
}
