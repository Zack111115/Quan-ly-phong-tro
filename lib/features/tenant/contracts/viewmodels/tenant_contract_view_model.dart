import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/tenant/contracts/models/tenant_contract_detail_model.dart';
import 'package:roomease/features/tenant/contracts/repositories/tenant_contract_repository.dart';

class TenantContractViewModel extends ChangeNotifier {
  final TenantContractRepository _repository;

  TenantContractViewModel({TenantContractRepository? repository})
    : _repository = repository ?? TenantContractRepository();

  String _searchQuery = '';
  String _statusFilter = 'all';
  bool _isDisposed = false;

  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;

  Stream<List<ContractModel>> watchMyContracts() {
    return _repository.watchMyContracts();
  }

  Future<TenantContractDetailModel> loadContractDetail(ContractModel contract) {
    return _repository.loadContractDetail(contract);
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim().toLowerCase();
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    notifyListeners();
  }

  List<ContractModel> filterContracts(List<ContractModel> contracts) {
    return contracts.where((contract) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          contract.contractCode.toLowerCase().contains(_searchQuery) ||
          contract.propertyName.toLowerCase().contains(_searchQuery) ||
          contract.roomName.toLowerCase().contains(_searchQuery) ||
          contract.tenantNames.any(
            (name) => name.toLowerCase().contains(_searchQuery),
          );

      final status = contract.displayStatus;
      final matchesStatus = switch (_statusFilter) {
        'active' => status == ContractStatus.active,
        'expiring' => status == ContractStatus.expiring,
        'expired' => status == ContractStatus.expired,
        'terminated' => status == ContractStatus.terminated,
        _ => true,
      };

      return matchesSearch && matchesStatus;
    }).toList();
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
