import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/settings/models/settings_model.dart';
import 'package:roomease/features/owner/settings/repositories/settings_repository.dart';

class SettingsViewModel extends ChangeNotifier {
  final SettingsRepository _repository;

  SettingsModel? account;

  bool isChangingPassword = false;

  bool isDeletingAccount = false;

  String? errorMessage;
  bool _isDisposed = false;

  SettingsViewModel({SettingsRepository? repository})
    : _repository = repository ?? SettingsRepository() {
    loadAccount();
  }

  // =====================================================
  // TẢI THÔNG TIN TÀI KHOẢN
  // =====================================================

  void loadAccount() {
    try {
      account = _repository.getCurrentAccount();
      errorMessage = null;
    } catch (error) {
      account = null;
      errorMessage = AppErrorMessage.format(error);
    }

    _notifySafely();
  }

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  // =====================================================
  // ĐỔI MẬT KHẨU
  // =====================================================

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
      errorMessage = _getFirebaseError(error.code);
    } catch (error) {
      errorMessage = AppErrorMessage.format(error);
    }

    isChangingPassword = false;
    notifyListeners();

    return false;
  }

  // =====================================================
  // XÓA TÀI KHOẢN
  // =====================================================

  Future<bool> deleteAccount({required String password}) async {
    if (isDeletingAccount) return false;

    isDeletingAccount = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteAccount(password: password);

      account = null;
      isDeletingAccount = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (error) {
      errorMessage = _getFirebaseError(error.code);
    } catch (error) {
      errorMessage = AppErrorMessage.format(error);
    }

    isDeletingAccount = false;
    notifyListeners();
    return false;
  }

  // =====================================================
  // XỬ LÝ LỖI FIREBASE
  // =====================================================

  String _getFirebaseError(String code) {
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

      case 'user-disabled':
        return 'Tài khoản đã bị vô hiệu hóa.';

      default:
        return 'Không thể đổi mật khẩu. Mã lỗi: $code';
    }
  }
}
