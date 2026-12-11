import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  AuthViewModel({AuthRepository? authRepository})
    : _authRepository = authRepository ?? AuthRepository();

  // Trạng thái xử lý
  bool _isLoading = false;
  bool _isDisposed = false;

  bool get isLoading => _isLoading;

  // Thông báo lỗi
  String? _errorMessage;

  String? get errorMessage => _errorMessage;

  // Thông báo thành công
  String? _successMessage;

  String? get successMessage => _successMessage;

  // Người dùng hiện tại
  UserModel? _currentUser;

  UserModel? get currentUser => _currentUser;

  // Trạng thái đăng nhập
  bool get isLoggedIn => _currentUser != null;

  // Lấy Firebase User hiện tại
  User? get firebaseUser => _authRepository.currentUser;

  // Cập nhật trạng thái loading
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // Xóa thông báo
  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  // Đăng ký tài khoản
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
    String phone = '',
  }) async {
    _setLoading(true);
    clearMessages();

    try {
      final user = await _authRepository.register(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
        phone: phone,
      );

      _currentUser = user;
      _successMessage = 'Đăng ký tài khoản thành công!';

      return true;
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Đăng nhập
  Future<bool> login({required String email, required String password}) async {
    _setLoading(true);
    clearMessages();

    try {
      final user = await _authRepository.login(
        email: email,
        password: password,
      );

      _currentUser = user;
      _successMessage = 'Đăng nhập thành công!';

      return true;
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
      _currentUser = null;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Đăng xuất
  Future<bool> logout() async {
    _setLoading(true);
    clearMessages();

    try {
      await _authRepository.logout();

      _currentUser = null;
      _successMessage = 'Đăng xuất thành công!';

      return true;
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Tải hồ sơ người dùng đang đăng nhập
  Future<void> loadCurrentUser() async {
    final firebaseUser = _authRepository.currentUser;

    if (firebaseUser == null) {
      _currentUser = null;
      notifyListeners();
      return;
    }

    _setLoading(true);

    try {
      _currentUser = await _authRepository.getUserProfile(firebaseUser.uid);
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
      _currentUser = null;
    } finally {
      _setLoading(false);
    }
  }

  // Cập nhật hồ sơ
  Future<bool> updateProfile({
    String? fullName,
    String? phone,
    String? avatarUrl,
    bool clearAvatarUrl = false,
  }) async {
    final user = _currentUser;

    if (user == null) {
      _errorMessage = 'Bạn chưa đăng nhập.';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    clearMessages();

    try {
      await _authRepository.updateProfile(
        uid: user.uid,
        fullName: fullName,
        phone: phone,
        avatarUrl: avatarUrl,
        clearAvatarUrl: clearAvatarUrl,
      );

      _currentUser = await _authRepository.getUserProfile(user.uid);

      _successMessage = 'Cập nhật thông tin thành công!';
      return true;
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Kiểm tra vai trò
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  bool get isOwner => _currentUser?.isOwner ?? false;

  bool get isTenant => _currentUser?.isTenant ?? false;

  // Xử lý thông báo lỗi
  String _cleanErrorMessage(Object error) {
    return AppErrorMessage.format(error);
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
