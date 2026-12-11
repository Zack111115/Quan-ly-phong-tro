import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/tenants/models/tenant_model.dart';
import 'package:roomease/features/owner/tenants/repositories/tenant_repository.dart';

class TenantViewModel extends ChangeNotifier {
  final TenantRepository _repository;

  bool _isSaving = false;
  bool _isDisposed = false;

  TenantViewModel({TenantRepository? repository})
    : _repository = repository ?? TenantRepository();

  bool get isSaving => _isSaving;

  // Theo dõi toàn bộ người thuê của chủ trọ.
  Stream<List<TenantModel>> watchMyTenants() {
    return _repository.watchMyTenants();
  }

  // Theo dõi người thuê theo nhà trọ.
  Stream<List<TenantModel>> watchTenantsByProperty(String propertyId) {
    return _repository.watchTenantsByProperty(propertyId);
  }

  // Lấy chi tiết người thuê.
  Future<TenantModel?> getTenantById(String tenantId) {
    return _repository.getTenantById(tenantId);
  }

  // Thêm người thuê.
  Future<String> addTenant(TenantModel tenant) async {
    String tenantId = '';

    await _execute(() async {
      tenantId = await _repository.addTenant(tenant);
    });

    return tenantId;
  }

  // Cập nhật người thuê.
  Future<void> updateTenant(TenantModel tenant) async {
    await _execute(() async {
      await _repository.updateTenant(tenant);
    });
  }

  // Liên kết tài khoản người thuê theo UID.
  Future<void> linkTenantAccount({
    required String tenantId,
    required String userId,
  }) async {
    await _execute(() async {
      await _repository.linkTenantAccount(
        tenantId: tenantId,
        userId: userId,
      );
    });
  }

  // Ngừng hoạt động hồ sơ người thuê.
  Future<void> deactivateTenant(String tenantId) async {
    await _execute(() async {
      await _repository.deactivateTenant(tenantId);
    });
  }

  // Khôi phục hồ sơ người thuê.
  Future<void> activateTenant(String tenantId) async {
    await _execute(() async {
      await _repository.activateTenant(tenantId);
    });
  }

  // Kiểm tra số điện thoại đã tồn tại.
  Future<bool> isPhoneExists(String phone, {String? excludeTenantId}) {
    return _repository.isPhoneExists(phone, excludeTenantId: excludeTenantId);
  }

  // Tìm thông tin người dùng theo Firebase UID.
  Future<Map<String, dynamic>?> findUserByUid(String uid) {
    return _repository.findUserByUid(uid);
  }

  // Xử lý trạng thái lưu dữ liệu.
  Future<void> _execute(Future<void> Function() action) async {
    if (_isDisposed) {
      throw StateError('TenantViewModel đã được giải phóng.');
    }

    if (_isSaving) {
      throw StateError('Một thao tác khác đang được thực hiện.');
    }

    _isSaving = true;
    notifyListeners();

    try {
      await action();
    } finally {
      _isSaving = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
