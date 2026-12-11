import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/tenant/invoices/repositories/tenant_invoice_repository.dart';

class TenantInvoiceViewModel extends ChangeNotifier {
  final TenantInvoiceRepository _repository;

  TenantInvoiceViewModel({TenantInvoiceRepository? repository})
    : _repository = repository ?? TenantInvoiceRepository();

  String _searchQuery = '';
  String _statusFilter = 'all';
  bool _isDisposed = false;

  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;

  Stream<List<InvoiceModel>> watchMyInvoices() {
    return _repository.watchMyInvoices();
  }

  Stream<InvoiceModel?> watchInvoiceById(String invoiceId) {
    return _repository.watchInvoiceById(invoiceId);
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim().toLowerCase();
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    notifyListeners();
  }

  List<InvoiceModel> filterInvoices(List<InvoiceModel> invoices) {
    return invoices.where((invoice) {
      final period = '${invoice.billingMonth}/${invoice.billingYear}';
      final matchesSearch =
          _searchQuery.isEmpty ||
          invoice.invoiceCode.toLowerCase().contains(_searchQuery) ||
          invoice.propertyName.toLowerCase().contains(_searchQuery) ||
          invoice.roomName.toLowerCase().contains(_searchQuery) ||
          period.contains(_searchQuery);

      final status = invoice.displayStatus;
      final matchesStatus = switch (_statusFilter) {
        'unpaid' => status == InvoiceStatus.unpaid,
        'partial' => status == InvoiceStatus.partial,
        'overdue' => status == InvoiceStatus.overdue,
        'paid' => status == InvoiceStatus.paid,
        'cancelled' => status == InvoiceStatus.cancelled,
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
