import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/tenant/payments/repositories/tenant_payment_repository.dart';

class TenantPaymentViewModel extends ChangeNotifier {
  final TenantPaymentRepository _repository;

  TenantPaymentViewModel({TenantPaymentRepository? repository})
    : _repository = repository ?? TenantPaymentRepository();

  String _searchQuery = '';
  String _statusFilter = 'all';
  bool _isDisposed = false;

  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;

  Stream<List<PaymentModel>> watchMyPayments() {
    return _repository.watchMyPayments();
  }

  Stream<List<PaymentModel>> watchPaymentsByInvoice(String invoiceId) {
    return _repository.watchPaymentsByInvoice(invoiceId);
  }

  Stream<PaymentModel?> watchPaymentById(String paymentId) {
    return _repository.watchPaymentById(paymentId);
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim().toLowerCase();
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    notifyListeners();
  }

  List<PaymentModel> filterPayments(List<PaymentModel> payments) {
    return payments.where((payment) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          payment.invoiceCode.toLowerCase().contains(_searchQuery) ||
          payment.propertyName.toLowerCase().contains(_searchQuery) ||
          payment.roomName.toLowerCase().contains(_searchQuery) ||
          payment.transactionCode.toLowerCase().contains(_searchQuery);

      final matchesStatus =
          _statusFilter == 'all' || payment.status.value == _statusFilter;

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
