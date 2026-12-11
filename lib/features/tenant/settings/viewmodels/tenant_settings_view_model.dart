import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/tenant/settings/models/tenant_profile_model.dart';
import 'package:roomease/features/tenant/settings/repositories/tenant_settings_repository.dart';

class TenantSettingsViewModel extends ChangeNotifier {
  final TenantSettingsRepository _repository;

  bool isSavingProfile = false;
  bool isChangingPassword = false;
  bool isDeletingAccount = false;
  bool _isDisposed = false;
  String? errorMessage;

  TenantSettingsViewModel({TenantSettingsRepository? repository})
    : _repository = repository ?? TenantSettingsRepository();

  Stream<TenantProfileModel> watchProfile() {
    return _repository.watchProfile();
  }

  Future<bool> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    if (isSavingProfile) return false;
    isSavingProfile = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.updateProfile(fullName: fullName, phone: phone);
      isSavingProfile = false;
      notifyListeners();
      return true;
    } catch (error) {
      errorMessage = AppErrorMessage.format(error);
      isSavingProfile = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (isChangingPassword) return false;
    isChangingPassword = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      isChangingPassword = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (error) {
      errorMessage = _mapAuthError(error.code);
    } catch (error) {
      errorMessage = AppErrorMessage.format(error);
    }

    isChangingPassword = false;
    notifyListeners();
    return false;
  }

  Future<bool> deleteAccount({required String password}) async {
    if (isDeletingAccount) return false;
    isDeletingAccount = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteAccount(password: password);
      isDeletingAccount = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (error) {
      errorMessage = _mapAuthError(error.code);
    } catch (error) {
      errorMessage = AppErrorMessage.format(error);
    }

    isDeletingAccount = false;
    notifyListeners();
    return false;
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'Mật khẩu hiện tại không chính xác.';
      case 'weak-password':
        return 'Mật khẩu mới chưa đủ mạnh.';
      case 'requires-recent-login':
        return 'Phiên đăng nhập đã cũ. Vui lòng đăng nhập lại.';
      case 'network-request-failed':
        return 'Không có kết nối mạng.';
      case 'too-many-requests':
        return 'Bạn đã thử quá nhiều lần. Vui lòng thử lại sau.';
      default:
        return 'Thao tác thất bại. Mã lỗi: $code';
    }
  }

  // Gửi yêu cầu liên kết với chủ trọ theo UID.
  Future<bool> sendOwnerLinkRequest({
    required String ownerUid,
    required String tenantName,
    required String tenantPhone,
    required String tenantEmail,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      errorMessage = 'Bạn chưa đăng nhập.';
      notifyListeners();
      return false;
    }

    try {
      await _repository.sendOwnerLinkRequest(
        ownerUid: ownerUid,
        tenantUid: user.uid,
        tenantName: tenantName,
        tenantPhone: tenantPhone,
        tenantEmail: tenantEmail,
      );
      return true;
    } catch (error) {
      errorMessage = AppErrorMessage.format(error);
      notifyListeners();
      return false;
    }
  }

  @override
  void notifyListeners() {
    if (_isDisposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
