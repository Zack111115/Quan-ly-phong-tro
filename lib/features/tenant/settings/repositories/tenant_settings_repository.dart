import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/auth/models/user_model.dart';
import 'package:roomease/features/auth/repositories/auth_repository.dart';
import 'package:roomease/features/owner/tenants/models/tenant_model.dart';
import 'package:roomease/features/tenant/settings/models/tenant_profile_model.dart';
import 'package:roomease/features/tenant/shared/tenant_firestore_helper.dart';

class TenantSettingsRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final AuthRepository _authRepository;

  TenantSettingsRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    AuthRepository? authRepository,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _authRepository =
           authRepository ??
           AuthRepository(
             firebaseAuth: auth ?? FirebaseAuth.instance,
             firestore: firestore ?? FirebaseFirestore.instance,
           );

  /// Theo dõi hồ sơ tài khoản và hồ sơ người thuê đang liên kết.
  Stream<TenantProfileModel> watchProfile() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.error(Exception('Bạn chưa đăng nhập.'));
    }

    final controller = StreamController<TenantProfileModel>();
    UserModel? currentUserModel;
    TenantModel? currentTenant;
    String propertyName = '';
    String roomName = '';
    bool userLoaded = false;
    bool tenantLoaded = false;
    bool isClosed = false;
    int contextVersion = 0;

    void emit() {
      if (isClosed || !userLoaded || !tenantLoaded) return;
      final fallbackUser =
          currentUserModel ??
          UserModel(
            uid: user.uid,
            fullName: user.displayName ?? '',
            email: user.email ?? '',
            role: 'tenant',
          );
      controller.add(
        TenantProfileModel(
          user: fallbackUser,
          linkedTenant: currentTenant,
          propertyName: propertyName,
          roomName: roomName,
        ),
      );
    }

    final userSub = _authRepository
        .watchUserProfile(user.uid)
        .listen(
          (profile) {
            currentUserModel = profile;
            userLoaded = true;
            emit();
          },
          onError: (Object error) {
            if (!isClosed) controller.addError(error);
          },
        );

    final tenantSub =
        TenantFirestoreHelper.watchLinkedTenants(
          firestore: _firestore,
          auth: _auth,
        ).listen(
          (tenants) async {
            final myVersion = ++contextVersion;
            currentTenant = tenants.isNotEmpty ? tenants.first : null;
            propertyName = '';
            roomName = '';

            if (currentTenant != null) {
              final results = await Future.wait<Map<String, dynamic>?>([
                currentTenant!.propertyId.isNotEmpty
                    ? TenantFirestoreHelper.readDocSafely(
                        _firestore
                            .collection('properties')
                            .doc(currentTenant!.propertyId),
                      )
                    : Future.value(null),
                (currentTenant!.roomId ?? '').isNotEmpty
                    ? TenantFirestoreHelper.readDocSafely(
                        _firestore
                            .collection('rooms')
                            .doc(currentTenant!.roomId!),
                      )
                    : Future.value(null),
              ]);
              if (isClosed || myVersion != contextVersion) return;
              propertyName = results[0]?['name'] as String? ?? '';
              final roomCode = results[1]?['roomCode'] as String? ?? '';
              final rName = results[1]?['name'] as String? ?? '';
              roomName = roomCode.isNotEmpty ? roomCode : rName;
            }

            tenantLoaded = true;
            emit();
          },
          onError: (Object error) {
            if (!isClosed) controller.addError(error);
          },
        );

    controller.onCancel = () async {
      isClosed = true;
      await userSub.cancel();
      await tenantSub.cancel();
    };

    return controller.stream;
  }

  /// Cập nhật họ tên và số điện thoại tài khoản.
  Future<void> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Phiên đăng nhập đã hết hạn.');
    }

    final trimmedName = fullName.trim();
    final trimmedPhone = phone.trim();

    if (trimmedName.isEmpty || trimmedName.length > 100) {
      throw Exception('Họ tên phải từ 1 đến 100 ký tự.');
    }
    if (trimmedPhone.length > 20) {
      throw Exception('Số điện thoại không được vượt quá 20 ký tự.');
    }

    await _authRepository.updateProfile(
      uid: user.uid,
      fullName: trimmedName,
      phone: trimmedPhone,
    );
  }

  /// Đổi mật khẩu tài khoản hiện tại.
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

    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
    await user.reload();
  }

  /// Xóa tài khoản người thuê (xóa hồ sơ users/{uid} và tài khoản Auth).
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
    await _firestore.collection('users').doc(user.uid).delete();
    await user.delete();
  }

  // Tìm thông tin chủ trọ theo Firebase UID.
  Future<Map<String, dynamic>?> findOwnerByUid(String ownerUid) async {
    final snapshot =
        await _firestore.collection('users').doc(ownerUid.trim()).get();
    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }
    final data = snapshot.data()!;
    if (data['role'] != 'owner') {
      return null;
    }
    return data;
  }

  // Gửi yêu cầu liên kết tenant với owner (lưu vào collection tenant_owner_links).
  Future<void> sendOwnerLinkRequest({
    required String ownerUid,
    required String tenantUid,
    required String tenantName,
    required String tenantPhone,
    required String tenantEmail,
  }) async {
    final ownerUidTrimmed = ownerUid.trim();
    final tenantUidTrimmed = tenantUid.trim();

    if (ownerUidTrimmed.isEmpty) {
      throw Exception('Vui lòng nhập UID chủ trọ.');
    }
    if (tenantUidTrimmed.isEmpty) {
      throw Exception('UID người thuê không hợp lệ.');
    }

    // Kiểm tra owner tồn tại.
    final ownerData = await findOwnerByUid(ownerUidTrimmed);
    if (ownerData == null) {
      throw Exception('Không tìm thấy chủ trọ với UID này.');
    }

    // Kiểm tra đã có yêu cầu liên kết chưa.
    final existing = await _firestore
        .collection('tenant_owner_links')
        .where('ownerId', isEqualTo: ownerUidTrimmed)
        .where('tenantUserId', isEqualTo: tenantUidTrimmed)
        .where('status', isEqualTo: 'pending')
        .get();

    if (existing.docs.isNotEmpty) {
      throw Exception('Đã có yêu cầu liên kết đang chờ xử lý với chủ trọ này.');
    }

    await _firestore.collection('tenant_owner_links').add({
      'ownerId': ownerUidTrimmed,
      'tenantUserId': tenantUidTrimmed,
      'tenantName': tenantName.trim(),
      'tenantPhone': tenantPhone.trim(),
      'tenantEmail': tenantEmail.trim(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
