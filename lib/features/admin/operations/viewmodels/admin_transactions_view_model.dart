import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/admin/operations/repositories/admin_operations_repository.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';

/// ViewModel theo dõi toàn bộ hóa đơn & giao dịch thanh toán trên hệ thống.
class AdminTransactionsViewModel extends ChangeNotifier {
  final AdminOperationsRepository _repository;

  List<PaymentModel> _allPayments = [];
  List<InvoiceModel> _allInvoices = [];

  StreamSubscription<List<PaymentModel>>? _paymentSub;
  StreamSubscription<List<InvoiceModel>>? _invoiceSub;

  bool _isLoadingPayments = true;
  bool _isLoadingInvoices = true;
  bool _isDisposed = false;
  String? _errorMessage;

  String _searchQuery = '';
  String _paymentStatusFilter = 'all';
  String _invoiceStatusFilter = 'all';

  AdminTransactionsViewModel({
    AdminOperationsRepository? repository,
    bool autoStart = true,
  }) : _repository = repository ?? AdminOperationsRepository() {
    if (autoStart) {
      start();
    }
  }

  bool get isLoading => _isLoadingPayments || _isLoadingInvoices;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String get paymentStatusFilter => _paymentStatusFilter;
  String get invoiceStatusFilter => _invoiceStatusFilter;

  List<PaymentModel> get allPayments => List.unmodifiable(_allPayments);
  List<InvoiceModel> get allInvoices => List.unmodifiable(_allInvoices);

  int get confirmedPaymentAmount => _allPayments
      .where((p) => p.status == PaymentStatus.confirmed)
      .fold(0, (sum, p) => sum + p.amount);

  int get pendingPaymentAmount => _allPayments
      .where((p) => p.status == PaymentStatus.pending)
      .fold(0, (sum, p) => sum + p.amount);

  int get outstandingInvoiceAmount => _allInvoices
      .where((i) => !i.isCancelled)
      .fold(0, (sum, i) => sum + i.remainingAmount);

  List<PaymentModel> get filteredPayments {
    final q = _searchQuery.trim().toLowerCase();
    return _allPayments.where((payment) {
      final matchesStatus =
          _paymentStatusFilter == 'all' ||
          payment.status.value == _paymentStatusFilter;
      final matchesQuery =
          q.isEmpty ||
          payment.invoiceCode.toLowerCase().contains(q) ||
          payment.propertyName.toLowerCase().contains(q) ||
          payment.roomName.toLowerCase().contains(q) ||
          payment.transactionCode.toLowerCase().contains(q) ||
          payment.tenantNames.any((n) => n.toLowerCase().contains(q));
      return matchesStatus && matchesQuery;
    }).toList();
  }

  List<InvoiceModel> get filteredInvoices {
    final q = _searchQuery.trim().toLowerCase();
    return _allInvoices.where((invoice) {
      final status = invoice.displayStatus.name;
      final matchesStatus =
          _invoiceStatusFilter == 'all' || status == _invoiceStatusFilter;
      final period = '${invoice.billingMonth}/${invoice.billingYear}';
      final matchesQuery =
          q.isEmpty ||
          invoice.invoiceCode.toLowerCase().contains(q) ||
          invoice.propertyName.toLowerCase().contains(q) ||
          invoice.roomName.toLowerCase().contains(q) ||
          period.contains(q) ||
          invoice.tenantNames.any((n) => n.toLowerCase().contains(q));
      return matchesStatus && matchesQuery;
    }).toList();
  }

  void start() {
    _paymentSub?.cancel();
    _invoiceSub?.cancel();
    _isLoadingPayments = _allPayments.isEmpty;
    _isLoadingInvoices = _allInvoices.isEmpty;
    _errorMessage = null;
    _notifySafely();

    _paymentSub = _repository.watchPayments().listen(
      (payments) {
        _allPayments = payments;
        _isLoadingPayments = false;
        _notifySafely();
      },
      onError: (error) {
        _isLoadingPayments = false;
        _errorMessage = AppErrorMessage.format(error);
        _notifySafely();
      },
    );

    _invoiceSub = _repository.watchInvoices().listen(
      (invoices) {
        _allInvoices = invoices;
        _isLoadingInvoices = false;
        _notifySafely();
      },
      onError: (error) {
        _isLoadingInvoices = false;
        _errorMessage = AppErrorMessage.format(error);
        _notifySafely();
      },
    );
  }

  Future<void> refresh() async => start();

  void setSearchQuery(String query) {
    _searchQuery = query;
    _notifySafely();
  }

  void setPaymentStatusFilter(String status) {
    _paymentStatusFilter = status;
    _notifySafely();
  }

  void setInvoiceStatusFilter(String status) {
    _invoiceStatusFilter = status;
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
    _paymentSub?.cancel();
    _invoiceSub?.cancel();
    super.dispose();
  }
}
