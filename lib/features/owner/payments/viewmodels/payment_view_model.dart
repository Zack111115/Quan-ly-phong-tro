import 'package:flutter/foundation.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/payments/repositories/payment_repository.dart';

class PaymentViewModel extends ChangeNotifier {
  final PaymentRepository _repository;

  PaymentViewModel({PaymentRepository? repository})
    : _repository = repository ?? PaymentRepository();

  // =====================================================
  // TRẠNG THÁI
  // =====================================================

  bool _isSaving = false;

  bool get isSaving => _isSaving;

  String? _errorMessage;

  String? get errorMessage => _errorMessage;

  String? _successMessage;

  String? get successMessage => _successMessage;

  bool _isDisposed = false;

  // =====================================================
  // XÓA THÔNG BÁO
  // =====================================================

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;

    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // =====================================================
  // THEO DÕI DANH SÁCH GIAO DỊCH
  // =====================================================

  Stream<List<PaymentModel>> watchMyPayments() {
    return _repository.watchMyPayments();
  }

  // =====================================================
  // THEO DÕI GIAO DỊCH THEO HÓA ĐƠN
  // =====================================================

  Stream<List<PaymentModel>> watchPaymentsByInvoice(String invoiceId) {
    return _repository.watchPaymentsByInvoice(invoiceId);
  }

  // =====================================================
  // LẤY CHI TIẾT GIAO DỊCH
  // =====================================================

  Future<PaymentModel?> getPaymentById(String paymentId) async {
    try {
      _errorMessage = null;

      return await _repository.getPaymentById(paymentId);
    } catch (e) {
      _errorMessage = _getErrorMessage(e);

      if (!_isDisposed) {
        notifyListeners();
      }

      rethrow;
    }
  }

  // =====================================================
  // TẠO GIAO DỊCH
  // =====================================================

  Future<String?> createPayment({
    required InvoiceModel invoice,
    required int amount,
    required PaymentMethod method,
    String transactionCode = '',
    String note = '',
  }) {
    return _execute<String>(
      action: () => _repository.createPayment(
        invoice: invoice,
        amount: amount,
        method: method,
        transactionCode: transactionCode,
        note: note,
      ),
      successMessage: 'Tạo giao dịch thanh toán thành công.',
    );
  }

  // =====================================================
  // XÁC NHẬN THANH TOÁN
  // =====================================================

  Future<bool> confirmPayment(String paymentId) async {
    if (_isSaving || _isDisposed) {
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;

    notifyListeners();

    try {
      // Repository trả về Future<void>.
      // Không gán kết quả vào biến success.
      await _repository.confirmPayment(paymentId);

      _successMessage = 'Đã xác nhận thanh toán thành công.';

      return true;
    } catch (e) {
      _errorMessage = _getErrorMessage(e);

      return false;
    } finally {
      _isSaving = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  // =====================================================
  // TỪ CHỐI THANH TOÁN
  // =====================================================

  Future<bool> rejectPayment({
    required String paymentId,
    String reason = '',
  }) async {
    if (_isSaving || _isDisposed) {
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;

    notifyListeners();

    try {
      // Repository trả về Future<void>.
      await _repository.rejectPayment(paymentId: paymentId, reason: reason);

      _successMessage = 'Đã từ chối giao dịch thanh toán.';

      return true;
    } catch (e) {
      _errorMessage = _getErrorMessage(e);

      return false;
    } finally {
      _isSaving = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  // =====================================================
  // HÀM XỬ LÝ CHUNG
  // =====================================================

  Future<T?> _execute<T>({
    required Future<T> Function() action,
    required String successMessage,
  }) async {
    if (_isSaving || _isDisposed) {
      return null;
    }

    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;

    notifyListeners();

    try {
      final result = await action();

      _successMessage = successMessage;

      return result;
    } catch (e) {
      _errorMessage = _getErrorMessage(e);

      return null;
    } finally {
      _isSaving = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  // =====================================================
  // XỬ LÝ THÔNG BÁO LỖI
  // =====================================================

  String _getErrorMessage(Object error) {
    return AppErrorMessage.format(error);
  }

  // =====================================================
  // GIẢI PHÓNG TÀI NGUYÊN
  // =====================================================

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
