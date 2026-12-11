import 'package:flutter/foundation.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/invoices/repositories/invoice_repository.dart';

class InvoiceViewModel extends ChangeNotifier {
  final InvoiceRepository _repository;

  InvoiceViewModel({InvoiceRepository? repository})
    : _repository = repository ?? InvoiceRepository();

  bool _isSaving = false;
  bool _isDisposed = false;
  String? _errorMessage;
  String? _successMessage;

  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();
  }

  // Theo dõi tất cả hóa đơn.
  Stream<List<InvoiceModel>> watchMyInvoices() {
    return _repository.watchMyInvoices();
  }

  // Theo dõi hóa đơn theo nhà trọ.
  Stream<List<InvoiceModel>> watchInvoicesByProperty(String propertyId) {
    return _repository.watchInvoicesByProperty(propertyId);
  }

  // Lấy chi tiết hóa đơn.
  Future<InvoiceModel?> getInvoiceById(String invoiceId) {
    return _repository.getInvoiceById(invoiceId);
  }

  // Tạo hóa đơn từ hợp đồng.
  Future<String?> createInvoice({
    required ContractModel contract,
    required int billingMonth,
    required int billingYear,
    required DateTime dueDate,
    required double electricityPrevious,
    required double electricityCurrent,
    required int electricityUnitPrice,
    required double waterPrevious,
    required double waterCurrent,
    required int waterUnitPrice,
    List<InvoiceServiceItem> serviceItems = const [],
    String otherDescription = '',
    int otherAmount = 0,
    String note = '',
  }) {
    return _execute<String>(
      () => _repository.createInvoice(
        contract: contract,
        billingMonth: billingMonth,
        billingYear: billingYear,
        dueDate: dueDate,
        electricityPrevious: electricityPrevious,
        electricityCurrent: electricityCurrent,
        electricityUnitPrice: electricityUnitPrice,
        waterPrevious: waterPrevious,
        waterCurrent: waterCurrent,
        waterUnitPrice: waterUnitPrice,
        serviceItems: serviceItems,
        otherDescription: otherDescription,
        otherAmount: otherAmount,
        note: note,
      ),
      successMessage: 'Tạo hóa đơn thành công.',
    );
  }

  // Cập nhật hóa đơn.
  Future<bool> updateInvoice(InvoiceModel invoice) async {
    final result = await _execute<bool>(() async {
      await _repository.updateInvoice(invoice);
      return true;
    }, successMessage: 'Cập nhật hóa đơn thành công.');

    return result ?? false;
  }

  // Hủy hóa đơn.
  Future<bool> cancelInvoice(String invoiceId) async {
    final result = await _execute<bool>(() async {
      await _repository.cancelInvoice(invoiceId);
      return true;
    }, successMessage: 'Hủy hóa đơn thành công.');

    return result ?? false;
  }

  // Xử lý chung các thao tác ghi dữ liệu.
  Future<T?> _execute<T>(
    Future<T> Function() action, {
    required String successMessage,
  }) async {
    if (_isSaving) return null;

    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;

    _notifySafely();

    try {
      final result = await action();

      _successMessage = successMessage;

      return result;
    } catch (error) {
      _errorMessage = _getErrorMessage(error);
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

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  String _getErrorMessage(Object error) {
    return AppErrorMessage.format(error);
  }
}
