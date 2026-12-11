import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/tenants/models/tenant_model.dart';

class TenantRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TenantRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _tenants =>
      _firestore.collection('tenants');

  String get _ownerId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Bạn cần đăng nhập lại.');
    }

    return user.uid;
  }

  // =====================================================
  // KIỂM TRA NHÀ TRỌ
  // =====================================================

  Future<void> _validateProperty(String propertyId) async {
    final snapshot = await _firestore
        .collection('properties')
        .doc(propertyId)
        .get();

    if (!snapshot.exists) {
      throw Exception('Nhà trọ không tồn tại.');
    }

    final data = snapshot.data();

    if (data == null || data['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền quản lý nhà trọ này.');
    }
  }

  // =====================================================
  // KIỂM TRA PHÒNG (NẾU CÓ CHỌN)
  // =====================================================

  Future<void> _validateRoom({
    required String propertyId,
    required String? roomId,
  }) async {
    if (roomId == null || roomId.isEmpty) return;

    final snapshot = await _firestore.collection('rooms').doc(roomId).get();

    if (!snapshot.exists) {
      throw Exception('Phòng được chọn không tồn tại.');
    }

    final data = snapshot.data();

    if (data == null ||
        data['ownerId'] != _ownerId ||
        data['propertyId'] != propertyId) {
      throw Exception('Phòng không thuộc nhà trọ đã chọn.');
    }

    if (data['status'] == 'maintenance') {
      throw Exception('Không thể chọn phòng đang bảo trì.');
    }
  }

  // =====================================================
  // KIỂM TRA SỐ ĐIỆN THOẠI TRÙNG
  // =====================================================

  Future<bool> isPhoneExists(String phone, {String? excludeTenantId}) async {
    final normalizedPhone = phone.trim();

    if (normalizedPhone.isEmpty) return false;

    final snapshot = await _tenants
        .where('ownerId', isEqualTo: _ownerId)
        .where('phone', isEqualTo: normalizedPhone)
        .get();

    return snapshot.docs.any((doc) => doc.id != excludeTenantId);
  }

  // =====================================================
  // LẤY DANH SÁCH NGƯỜI THUÊ
  // =====================================================

  Stream<List<TenantModel>> watchMyTenants() {
    return _tenants.where('ownerId', isEqualTo: _ownerId).snapshots().map((
      snapshot,
    ) {
      final tenants = snapshot.docs
          .map((doc) => TenantModel.fromMap(doc.id, doc.data()))
          .toList();

      tenants.sort(
        (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
      );

      return tenants;
    });
  }

  // =====================================================
  // LẤY NGƯỜI THUÊ THEO NHÀ TRỌ
  // =====================================================

  Stream<List<TenantModel>> watchTenantsByProperty(String propertyId) {
    return _tenants
        .where('ownerId', isEqualTo: _ownerId)
        .where('propertyId', isEqualTo: propertyId)
        .snapshots()
        .map((snapshot) {
          final tenants = snapshot.docs
              .map((doc) => TenantModel.fromMap(doc.id, doc.data()))
              .toList();

          tenants.sort(
            (a, b) =>
                a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
          );

          return tenants;
        });
  }

  Future<void> linkTenantAccount({
    required String tenantId,
    required String userId,
  }) async {
    final tenantReference = _tenants.doc(tenantId);
    final snapshot = await tenantReference.get();
    final data = snapshot.data();
    if (!snapshot.exists ||
        data == null ||
        data['ownerId'] != _ownerId ||
        data['status'] != 'active') {
      throw Exception(
        'Bạn không có quyền liên kết người thuê này hoặc hồ sơ đã ngừng hoạt động.',
      );
    }
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) {
      throw Exception('Vui lòng nhập UID tài khoản người thuê.');
    }

    final userSnapshot = await _firestore
        .collection('users')
        .doc(normalizedUserId)
        .get();
    final userData = userSnapshot.data();
    if (!userSnapshot.exists || userData == null) {
      throw Exception('Không tìm thấy tài khoản người dùng với UID này.');
    }
    if (userData['role'] != 'tenant') {
      throw Exception('Tài khoản này không có vai trò Người thuê (tenant).');
    }
    if (userData['status'] != 'active') {
      throw Exception('Tài khoản người thuê này chưa được kích hoạt.');
    }
    final accountEmail = (userData['email'] as String? ?? '').trim();
    if (accountEmail.isEmpty) {
      throw Exception('Tài khoản người thuê chưa có email hợp lệ.');
    }

    final tenantEmail = (data['email'] as String? ?? '').trim();
    if (tenantEmail.isNotEmpty &&
        tenantEmail.toLowerCase() != accountEmail.toLowerCase()) {
      throw Exception(
        'Email hồ sơ ($tenantEmail) phải trùng với email tài khoản ($accountEmail).',
      );
    }

    final currentLinkedUserId = data['userId'] as String?;
    if (currentLinkedUserId != null &&
        currentLinkedUserId.isNotEmpty &&
        currentLinkedUserId != normalizedUserId) {
      throw Exception('Hồ sơ này đã được liên kết với một tài khoản khác.');
    }

    final existingLink = await _tenants
        .where('ownerId', isEqualTo: _ownerId)
        .where('userId', isEqualTo: normalizedUserId)
        .get();
    if (existingLink.docs.any((doc) => doc.id != tenantId)) {
      throw Exception(
        'Tài khoản này đã được liên kết với hồ sơ người thuê khác.',
      );
    }

    await tenantReference.update({
      'email': accountEmail,
      'userId': normalizedUserId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // =====================================================
  // LẤY CHI TIẾT NGƯỜI THUÊ
  // =====================================================

  Future<TenantModel?> getTenantById(String tenantId) async {
    final snapshot = await _tenants.doc(tenantId).get();

    if (!snapshot.exists) return null;

    final data = snapshot.data();

    if (data == null || data['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền xem hồ sơ này.');
    }

    return TenantModel.fromMap(snapshot.id, data);
  }

  // =====================================================
  // THÊM NGƯỜI THUÊ
  // =====================================================

  Future<String> addTenant(
    TenantModel tenant, {
    String? allowDuplicatePhoneForUserId,
  }) async {
    if (tenant.fullName.trim().isEmpty) {
      throw Exception('Vui lòng nhập họ tên người thuê.');
    }

    if (tenant.phone.trim().isEmpty) {
      throw Exception('Vui lòng nhập số điện thoại.');
    }

    if (tenant.propertyId.isEmpty) {
      throw Exception('Vui lòng chọn nhà trọ.');
    }

    await _validateProperty(tenant.propertyId);

    await _validateRoom(propertyId: tenant.propertyId, roomId: tenant.roomId);

    final phoneExists = await isPhoneExists(tenant.phone);
    var sameLinkedAccountHasPhone = false;
    if (phoneExists && allowDuplicatePhoneForUserId != null) {
      final matchingLinkedProfiles = await _tenants
          .where('ownerId', isEqualTo: _ownerId)
          .where('phone', isEqualTo: tenant.phone.trim())
          .where('userId', isEqualTo: allowDuplicatePhoneForUserId)
          .limit(1)
          .get();
      sameLinkedAccountHasPhone = matchingLinkedProfiles.docs.isNotEmpty;
    }

    if (phoneExists && !sameLinkedAccountHasPhone) {
      throw Exception('Số điện thoại này đã tồn tại trong danh sách.');
    }

    final newTenant = tenant.copyWith(
      userId: null,
      clearUserId: true,
      status: 'active',
    );

    final document = await _tenants.add(newTenant.toCreateMap());

    return document.id;
  }

  // =====================================================
  // TÌM NGƯỜI DÙNG THEO UID (CHO VIỆC LIÊN KẾT NGƯỜI THUÊ)
  // =====================================================

  Future<Map<String, dynamic>?> findUserByUid(String uid) async {
    try {
      final snapshot = await _firestore.collection('users').doc(uid.trim()).get();
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return snapshot.data();
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw Exception(
          'Tài khoản này không thuộc vai trò Người thuê hoặc bạn không có quyền tra cứu UID này.',
        );
      }
      throw Exception(AppErrorMessage.format(error));
    }
  }

  Future<void> updateTenant(TenantModel tenant) async {
    if (tenant.id.isEmpty) {
      throw Exception('Mã hồ sơ người thuê không hợp lệ.');
    }

    if (tenant.fullName.trim().isEmpty) {
      throw Exception('Vui lòng nhập họ tên người thuê.');
    }

    if (tenant.phone.trim().isEmpty) {
      throw Exception('Vui lòng nhập số điện thoại.');
    }

    await _validateProperty(tenant.propertyId);

    await _validateRoom(propertyId: tenant.propertyId, roomId: tenant.roomId);

    final document = await _tenants.doc(tenant.id).get();

    if (!document.exists) {
      throw Exception('Hồ sơ người thuê không tồn tại.');
    }

    final currentData = document.data();

    if (currentData == null || currentData['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền chỉnh sửa hồ sơ này.');
    }

    final phoneExists = await isPhoneExists(
      tenant.phone,
      excludeTenantId: tenant.id,
    );

    if (phoneExists) {
      throw Exception('Số điện thoại này đã được sử dụng.');
    }

    await _tenants.doc(tenant.id).update(tenant.toUpdateMap());
  }

  // =====================================================
  // NGỪNG THEO DÕI NGƯỜI THUÊ (XÓA MỀM)
  // =====================================================

  Future<void> deactivateTenant(String tenantId) async {
    if (tenantId.trim().isEmpty) {
      throw Exception('Mã hồ sơ người thuê không hợp lệ.');
    }

    final document = await _tenants.doc(tenantId).get();

    if (!document.exists) {
      throw Exception('Hồ sơ người thuê không tồn tại.');
    }

    final data = document.data();

    if (data == null || data['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền thực hiện thao tác này.');
    }

    if (data['status'] == 'inactive') {
      throw Exception('Người thuê này đã ngừng hoạt động.');
    }

    await _tenants.doc(tenantId).update({
      'status': 'inactive',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // =====================================================
  // KHÔI PHỤC NGƯỜI THUÊ
  // =====================================================

  Future<void> activateTenant(String tenantId) async {
    if (tenantId.trim().isEmpty) {
      throw Exception('Mã hồ sơ người thuê không hợp lệ.');
    }

    final document = await _tenants.doc(tenantId).get();

    if (!document.exists) {
      throw Exception('Hồ sơ người thuê không tồn tại.');
    }

    final data = document.data();

    if (data == null || data['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền khôi phục hồ sơ này.');
    }

    if (data['status'] == 'active') {
      throw Exception('Người thuê này đang hoạt động.');
    }

    await _tenants.doc(tenantId).update({
      'status': 'active',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
