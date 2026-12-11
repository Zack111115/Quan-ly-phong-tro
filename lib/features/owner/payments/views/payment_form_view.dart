import 'package:material_ui/material_ui.dart';

import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/payments/viewmodels/payment_view_model.dart';

class PaymentFormView extends StatefulWidget {
  final InvoiceModel invoice;
  final String currentLanguage;
  final int pendingAmount;

  const PaymentFormView({
    super.key,
    required this.invoice,
    this.currentLanguage = 'vi',
    this.pendingAmount = 0,
  });

  @override
  State<PaymentFormView> createState() => _PaymentFormViewState();
}

class _PaymentFormViewState extends State<PaymentFormView> {
  final _formKey = GlobalKey<FormState>();

  final _amountController = TextEditingController();
  final _transactionCodeController = TextEditingController();
  final _noteController = TextEditingController();

  final PaymentViewModel _viewModel = PaymentViewModel();

  PaymentMethod _selectedMethod = PaymentMethod.cash;

  bool _isSaving = false;

  bool get _isVi => widget.currentLanguage == 'vi';

  int get _remainingAmount => widget.invoice.remainingAmount;

  int get _suggestedAmount {
    final afterPending = _remainingAmount - widget.pendingAmount;
    return afterPending > 0 ? afterPending : _remainingAmount;
  }

  @override
  void initState() {
    super.initState();
    if (_suggestedAmount > 0) {
      _amountController.text = _suggestedAmount.toString();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _transactionCodeController.dispose();
    _noteController.dispose();
    _viewModel.dispose();

    super.dispose();
  }

  String _formatCurrency(int amount) {
    return '${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')} đ';
  }

  Future<void> _submitPayment() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amount = int.tryParse(
      _amountController.text.trim().replaceAll(RegExp(r'[.,\s]'), ''),
    );

    if (amount == null || amount <= 0) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final paymentId = await _viewModel.createPayment(
        invoice: widget.invoice,
        amount: amount,
        method: _selectedMethod,
        transactionCode: _transactionCodeController.text.trim(),
        note: _noteController.text.trim(),
      );

      if (!mounted) return;

      if (paymentId != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isVi
                  ? 'Tạo phiếu thanh toán thành công.'
                  : 'Payment request created.',
            ),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context, paymentId);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _viewModel.errorMessage ??
                  (_isVi
                      ? 'Không thể tạo phiếu thanh toán.'
                      : 'Unable to create payment request.'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isVi ? 'Có lỗi xảy ra: $e' : 'An error occurred: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildInvoiceInformation() {
    final invoice = widget.invoice;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isVi ? 'Thông tin hóa đơn' : 'Invoice information',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
              _isVi ? 'Mã hóa đơn' : 'Invoice code',
              invoice.invoiceCode,
            ),
            _buildInfoRow(_isVi ? 'Nhà trọ' : 'Property', invoice.propertyName),
            _buildInfoRow(_isVi ? 'Phòng' : 'Room', invoice.roomName),
            _buildInfoRow(
              _isVi ? 'Tổng hóa đơn' : 'Total amount',
              _formatCurrency(invoice.totalAmount),
            ),
            _buildInfoRow(
              _isVi ? 'Đã thanh toán' : 'Paid amount',
              _formatCurrency(invoice.paidAmount),
            ),
            if (widget.pendingAmount > 0)
              _buildInfoRow(
                _isVi ? 'Đang chờ xác nhận' : 'Pending approval',
                _formatCurrency(widget.pendingAmount),
                valueColor: Colors.blue,
              ),
            const Divider(height: 24),
            _buildInfoRow(
              _isVi ? 'Còn phải thanh toán' : 'Remaining balance',
              _formatCurrency(_remainingAmount),
              valueColor: Colors.orange,
              isBold: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    Color? valueColor,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: Colors.grey.shade700)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodField() {
    return DropdownButtonFormField<PaymentMethod>(
      initialValue: _selectedMethod,
      decoration: InputDecoration(
        labelText: _isVi ? 'Phương thức thanh toán' : 'Payment method',
        prefixIcon: const Icon(Icons.payment),
        border: const OutlineInputBorder(),
      ),
      items: [
        DropdownMenuItem(
          value: PaymentMethod.cash,
          child: Text(_isVi ? 'Tiền mặt' : 'Cash'),
        ),
        DropdownMenuItem(
          value: PaymentMethod.bankTransfer,
          child: Text(_isVi ? 'Chuyển khoản' : 'Bank transfer'),
        ),
      ],
      onChanged: _isSaving
          ? null
          : (value) {
              if (value == null) return;

              setState(() {
                _selectedMethod = value;
              });
            },
    );
  }

  Widget _buildAmountField() {
    return TextFormField(
      controller: _amountController,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: _isVi ? 'Số tiền thanh toán' : 'Payment amount',
        hintText: _isVi ? 'Nhập số tiền' : 'Enter amount',
        prefixIcon: const Icon(Icons.payments_outlined),
        suffixText: 'VNĐ',
        border: const OutlineInputBorder(),
        helperText: _isVi
            ? 'Số tiền tối đa: ${_formatCurrency(_remainingAmount)}'
            : 'Maximum: ${_formatCurrency(_remainingAmount)}',
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return _isVi ? 'Vui lòng nhập số tiền.' : 'Please enter an amount.';
        }

        final amount = int.tryParse(
          value.trim().replaceAll(RegExp(r'[.,\s]'), ''),
        );

        if (amount == null) {
          return _isVi ? 'Số tiền không hợp lệ.' : 'Invalid amount.';
        }

        if (amount <= 0) {
          return _isVi
              ? 'Số tiền phải lớn hơn 0.'
              : 'Amount must be greater than 0.';
        }

        if (amount > _remainingAmount) {
          return _isVi
              ? 'Số tiền không được vượt quá số tiền còn nợ.'
              : 'Amount cannot exceed the remaining balance.';
        }

        return null;
      },
    );
  }

  Widget _buildTransactionCodeField() {
    if (_selectedMethod != PaymentMethod.bankTransfer) {
      return const SizedBox.shrink();
    }

    return TextFormField(
      controller: _transactionCodeController,
      textCapitalization: TextCapitalization.characters,
      decoration: InputDecoration(
        labelText: _isVi ? 'Mã giao dịch' : 'Transaction reference',
        hintText: _isVi
            ? 'Nhập mã giao dịch nếu có'
            : 'Enter reference code if available',
        prefixIcon: const Icon(Icons.receipt_long_outlined),
        border: const OutlineInputBorder(),
        helperText: _isVi
            ? 'Mã giao dịch dùng để đối chiếu thủ công.'
            : 'Used for manual reconciliation.',
      ),
      maxLength: 100,
    );
  }

  Widget _buildNoteField() {
    return TextFormField(
      controller: _noteController,
      maxLines: 3,
      maxLength: 500,
      decoration: InputDecoration(
        labelText: _isVi ? 'Ghi chú' : 'Note',
        hintText: _isVi ? 'Nhập ghi chú nếu cần...' : 'Optional note...',
        prefixIcon: const Icon(Icons.notes),
        border: const OutlineInputBorder(),
        alignLabelWithHint: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasRemainingAmount = _remainingAmount > 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isVi ? 'Tạo phiếu thanh toán' : 'Create payment'),
      ),
      body: !hasRemainingAmount
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 64,
                      color: Colors.green.shade600,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isVi
                          ? 'Hóa đơn đã được thanh toán đầy đủ.'
                          : 'This invoice is already paid in full.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(_isVi ? 'Quay lại' : 'Go back'),
                    ),
                  ],
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildInvoiceInformation(),
                    if (widget.pendingAmount > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.hourglass_top, color: Colors.blue),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _isVi
                                    ? 'Hiện đã có ${_formatCurrency(widget.pendingAmount)} đang chờ chủ trọ xác nhận. Hãy kiểm tra lại để tránh gửi trùng.'
                                    : 'There is currently ${_formatCurrency(widget.pendingAmount)} pending confirmation. Please verify before submitting another payment.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _isVi
                                      ? 'Thông tin thanh toán'
                                      : 'Payment details',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _isSaving
                                      ? null
                                      : () {
                                          _amountController.text =
                                              _remainingAmount.toString();
                                        },
                                  child: Text(
                                    _isVi ? 'Thanh toán hết' : 'Full balance',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildAmountField(),
                            const SizedBox(height: 16),
                            _buildPaymentMethodField(),
                            const SizedBox(height: 16),
                            _buildTransactionCodeField(),
                            const SizedBox(height: 8),
                            _buildNoteField(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, color: Colors.orange),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _isVi
                                  ? 'Phiếu mới sẽ ở trạng thái Chờ xác nhận. '
                                        'Số tiền chưa được cộng vào hóa đơn cho đến '
                                        'khi chủ trọ xác nhận.'
                                  : 'New requests start as Pending. The paid '
                                        'amount is added once the landlord confirms.',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _isSaving ? null : _submitPayment,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        _isSaving
                            ? (_isVi ? 'Đang tạo phiếu...' : 'Submitting...')
                            : (_isVi
                                  ? 'Tạo phiếu thanh toán'
                                  : 'Submit payment'),
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
