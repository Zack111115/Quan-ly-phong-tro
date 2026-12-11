import 'package:flutter/foundation.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/contracts/repositories/contract_repository.dart';

class ContractViewModel extends ChangeNotifier {
  final ContractRepository _repository;

  ContractViewModel({ContractRepository? repository})
    : _repository = repository ?? ContractRepository();

  String _searchQuery = '';
  ContractStatus? _selectedStatus;

  bool _isSaving = false;
  bool _isDisposed = false;
  String? _errorMessage;
  String? _successMessage;

  String get searchQuery => _searchQuery;

  ContractStatus? get selectedStatus => _selectedStatus;

  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;

  String? get successMessage => _successMessage;

  // =====================================================
  // THEO DÕI HỢP ĐỒNG
  // =====================================================

  Stream<List<ContractModel>> watchMyContracts() {
    return _repository.watchMyContracts();
  }

  // =====================================================
  // TÌM KIẾM VÀ LỌC
  // =====================================================

  List<ContractModel> filterContracts(List<ContractModel> contracts) {
    final query = _searchQuery.toLowerCase().trim();

    return contracts.where((contract) {
      final status = contract.displayStatus;

      final matchesSearch =
          query.isEmpty ||
          contract.contractCode.toLowerCase().contains(query) ||
          contract.roomName.toLowerCase().contains(query) ||
          contract.propertyName.toLowerCase().contains(query) ||
          contract.tenantNames.any(
            (name) => name.toLowerCase().contains(query),
          );

      final matchesStatus =
          _selectedStatus == null || status == _selectedStatus;

      return matchesSearch && matchesStatus;
    }).toList();
  }

  void search(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void filterByStatus(ContractStatus? status) {
    _selectedStatus = status;
    notifyListeners();
  }

  // =====================================================
  // THỐNG KÊ
  // =====================================================

  int totalContracts(List<ContractModel> contracts) {
    return contracts.length;
  }

  int activeContracts(List<ContractModel> contracts) {
    return contracts
        .where((item) => item.displayStatus == ContractStatus.active)
        .length;
  }

  int expiringContracts(List<ContractModel> contracts) {
    return contracts
        .where((item) => item.displayStatus == ContractStatus.expiring)
        .length;
  }

  int expiredContracts(List<ContractModel> contracts) {
    return contracts
        .where((item) => item.displayStatus == ContractStatus.expired)
        .length;
  }

  int terminatedContracts(List<ContractModel> contracts) {
    return contracts
        .where((item) => item.displayStatus == ContractStatus.terminated)
        .length;
  }

  // =====================================================
  // LẤY CHI TIẾT HỢP ĐỒNG
  // =====================================================

  Future<ContractModel?> getContractById(String id) {
    return _repository.getContractById(id);
  }

  // =====================================================
  // THÊM HỢP ĐỒNG
  // =====================================================

  Future<String?> addContract(ContractModel contract) async {
    return _execute(() async {
      final id = await _repository.addContract(contract);
      _successMessage = 'Tạo hợp đồng thành công.';
      return id;
    });
  }

  // =====================================================
  // CẬP NHẬT HỢP ĐỒNG
  // =====================================================

  Future<bool> updateContract(ContractModel contract) async {
    final result = await _execute(() async {
      await _repository.updateContract(contract);
      _successMessage = 'Cập nhật hợp đồng thành công.';
      return true;
    });

    return result ?? false;
  }

  // =====================================================
  // CHẤM DỨT HỢP ĐỒNG
  // =====================================================

  Future<bool> terminateContract(String contractId) async {
    final result = await _execute(() async {
      await _repository.terminateContract(contractId);
      _successMessage = 'Đã chấm dứt hợp đồng.';
      return true;
    });

    return result ?? false;
  }

  // =====================================================
  // XỬ LÝ TÁC VỤ
  // =====================================================

  Future<T?> _execute<T>(Future<T> Function() action) async {
    if (_isSaving) return null;

    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();

    try {
      return await action();
    } catch (error) {
      _errorMessage = AppErrorMessage.format(error);
      return null;
    } finally {
      _isSaving = false;
      _notifySafely();
    }
  }

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
