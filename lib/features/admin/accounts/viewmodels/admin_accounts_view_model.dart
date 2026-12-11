import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/admin/accounts/models/admin_user_model.dart';
import 'package:roomease/features/admin/accounts/repositories/admin_user_repository.dart';

/// ViewModel quản lý danh sách, tìm kiếm, lọc và trạng thái tài khoản toàn hệ thống.
class AdminAccountsViewModel extends ChangeNotifier {
  final AdminUserRepository _repository;

  List<AdminUserModel> _allUsers = [];
  StreamSubscription<List<AdminUserModel>>? _subscription;

  bool _isLoading = true;
  bool _isDisposed = false;
  String? _errorMessage;
  String? _updatingUid;

  String _searchQuery = '';
  String _roleFilter = 'all';
  String _statusFilter = 'all';

  AdminAccountsViewModel({
    AdminUserRepository? repository,
    bool autoStart = true,
  }) : _repository = repository ?? AdminUserRepository() {
    if (autoStart) {
      start();
    }
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get updatingUid => _updatingUid;
  String? get currentAdminUid => _repository.currentAdminUid;

  String get searchQuery => _searchQuery;
  String get roleFilter => _roleFilter;
  String get statusFilter => _statusFilter;

  List<AdminUserModel> get allUsers => List.unmodifiable(_allUsers);

  int get totalCount => _allUsers.length;
  int get ownerCount => _allUsers.where((u) => u.isOwner).length;
  int get tenantCount => _allUsers.where((u) => u.isTenant).length;
  int get adminCount => _allUsers.where((u) => u.isAdmin).length;
  int get activeCount => _allUsers.where((u) => u.isActive).length;
  int get inactiveCount => _allUsers.where((u) => u.isInactive).length;
  int get pendingCount => _allUsers.where((u) => u.isPending).length;

  List<AdminUserModel> get filteredUsers {
    final q = _searchQuery.trim().toLowerCase();
    return _allUsers.where((user) {
      final matchesRole = _roleFilter == 'all' || user.role == _roleFilter;
      final matchesStatus =
          _statusFilter == 'all' || user.status == _statusFilter;
      final matchesQuery =
          q.isEmpty ||
          user.fullName.toLowerCase().contains(q) ||
          user.email.toLowerCase().contains(q) ||
          user.phone.toLowerCase().contains(q) ||
          user.uid.toLowerCase().contains(q);
      return matchesRole && matchesStatus && matchesQuery;
    }).toList();
  }

  void start() {
    _subscription?.cancel();
    _isLoading = _allUsers.isEmpty;
    _errorMessage = null;
    _notifySafely();

    _subscription = _repository.watchUsers().listen(
      (users) {
        _allUsers = users;
        _isLoading = false;
        _errorMessage = null;
        _notifySafely();
      },
      onError: (error) {
        _isLoading = false;
        _errorMessage = AppErrorMessage.format(error);
        _notifySafely();
      },
    );
  }

  Future<void> refresh() async {
    start();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _notifySafely();
  }

  void setRoleFilter(String role) {
    _roleFilter = role;
    _notifySafely();
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    _notifySafely();
  }

  void clearFilters() {
    _searchQuery = '';
    _roleFilter = 'all';
    _statusFilter = 'all';
    _notifySafely();
  }

  Future<bool> setUserStatus({
    required String uid,
    required String status,
  }) async {
    if (_updatingUid != null) return false;

    _updatingUid = uid;
    _errorMessage = null;
    _notifySafely();

    try {
      await _repository.setUserStatus(uid: uid, status: status);
      return true;
    } catch (error) {
      _errorMessage = AppErrorMessage.format(error);
      return false;
    } finally {
      _updatingUid = null;
      _notifySafely();
    }
  }

  Future<AdminUserActivitySummary> loadUserActivitySummary(AdminUserModel user) {
    return _repository.getUserActivitySummary(user);
  }

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
