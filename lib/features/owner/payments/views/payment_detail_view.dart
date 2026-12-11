import 'package:material_ui/material_ui.dart';

import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/payments/viewmodels/payment_view_model.dart';
import 'package:roomease/features/owner/payments/views/reject_payment_dialog.dart';

class PaymentDetailView extends StatefulWidget {
  final String paymentId;

  const PaymentDetailView({super.key, required this.paymentId});

  @override
  State<PaymentDetailView> createState() => _PaymentDetailViewState();
}

class _PaymentDetailViewState extends State<PaymentDetailView> {
  late final PaymentViewModel _viewModel;

  PaymentModel? _payment;
  bool _isLoading = true;
  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _viewModel = PaymentViewModel();
    _loadPayment();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  // =====================================================
  // TẢI GIAO DỊCH
  // =====================================================

  Future<void> _loadPayment() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final payment = await _viewModel.getPaymentById(widget.paymentId);

      if (!mounted) return;

      setState(() {
        _payment = payment;
        _isLoading = false;
      });

      if (payment == null) {
        setState(() {
          _errorMessage = 'Không tìm thấy giao dịch.';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            _viewModel.errorMessage ?? 'Không thể tải thông tin giao dịch.';
      });
    }
  }

  // =====================================================
  // ĐỊNH DẠNG TIỀN
  // =====================================================

  String _formatMoney(int amount) {
    final value = amount.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < value.length; i++) {
      buffer.write(value[i]);

      final remaining = value.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return '${buffer.toString()} đ';
  }

  // =====================================================
  // ĐỊNH DẠNG NGÀY GIỜ
  // =====================================================

  String _formatDateTime(DateTime? date) {
    if (date == null) return 'Chưa có thông tin';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute - $day/$month/$year';
  }

  // =====================================================
  // XÁC NHẬN THANH TOÁN
  // =====================================================

  Future<void> _confirmPayment() async {
    final payment = _payment;

    if (payment == null || _isProcessing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xác nhận thanh toán'),
          content: Text(
            'Xác nhận đã nhận ${_formatMoney(payment.amount)} '
            'cho hóa đơn ${payment.invoiceCode}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    final success = await _viewModel.confirmPayment(payment.id);

    if (!mounted) return;

    setState(() {
      _isProcessing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Xác nhận thanh toán thành công.'
              : _viewModel.errorMessage ?? 'Không thể xác nhận thanh toán.',
        ),
      ),
    );

    if (success) {
      await _loadPayment();
    }
  }

  // =====================================================
  // TỪ CHỐI THANH TOÁN
  // =====================================================

  Future<void> _rejectPayment() async {
    final payment = _payment;

    if (payment == null || _isProcessing) return;

    final reason = await showDialog<String?>(
      context: context,
      builder: (_) => const RejectPaymentDialog(labelText: 'Lý do từ chối'),
    );

    if (reason == null || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    final success = await _viewModel.rejectPayment(
      paymentId: payment.id,
      reason: reason,
    );

    if (!mounted) return;

    setState(() {
      _isProcessing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Đã từ chối giao dịch.'
              : _viewModel.errorMessage ?? 'Không thể từ chối giao dịch.',
        ),
      ),
    );

    if (success) {
      await _loadPayment();
    }
  }

  // =====================================================
  // GIAO DIỆN CHÍNH
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        title: const Text(
          'Chi tiết thanh toán',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF173F35),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadPayment,
            icon: const Icon(Icons.refresh),
            tooltip: 'Tải lại',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null || _payment == null) {
      return _buildError();
    }

    final payment = _payment!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildPaymentHeader(payment),
        const SizedBox(height: 16),
        _buildAmountCard(payment),
        const SizedBox(height: 16),
        _buildInvoiceInformation(payment),
        const SizedBox(height: 16),
        _buildPaymentInformation(payment),
        const SizedBox(height: 16),
        _buildConfirmationInformation(payment),
        if (payment.isPending) ...[const SizedBox(height: 20), _buildActions()],
        const SizedBox(height: 30),
      ],
    );
  }

  // =====================================================
  // HEADER
  // =====================================================

  Widget _buildPaymentHeader(PaymentModel payment) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: const Color(0xFFD9EDE4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: Color(0xFF173F35),
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.invoiceCode,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: Color(0xFF173F35),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Giao dịch: ${payment.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
          ),
          _buildStatusBadge(payment),
        ],
      ),
    );
  }

  // =====================================================
  // SỐ TIỀN
  // =====================================================

  Widget _buildAmountCard(PaymentModel payment) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF173F35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            'Số tiền giao dịch',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Text(
            _formatMoney(payment.amount),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 29,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                payment.isCash
                    ? Icons.payments_outlined
                    : Icons.account_balance_outlined,
                color: Colors.white70,
                size: 18,
              ),
              const SizedBox(width: 7),
              Text(
                payment.displayMethod,
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =====================================================
  // THÔNG TIN HÓA ĐƠN
  // =====================================================

  Widget _buildInvoiceInformation(PaymentModel payment) {
    return _buildSection(
      title: 'Thông tin hóa đơn',
      icon: Icons.receipt_outlined,
      children: [
        _buildInfo('Mã hóa đơn', payment.invoiceCode),
        _buildInfo('Bất động sản', payment.propertyName),
        _buildInfo('Phòng', payment.roomName),
        _buildInfo(
          'Người thuê',
          payment.tenantNames.isEmpty
              ? 'Chưa có thông tin'
              : payment.tenantNames.join(', '),
        ),
        _buildInfo('Mã hợp đồng', payment.contractId),
      ],
    );
  }

  // =====================================================
  // THÔNG TIN GIAO DỊCH
  // =====================================================

  Widget _buildPaymentInformation(PaymentModel payment) {
    return _buildSection(
      title: 'Thông tin giao dịch',
      icon: Icons.account_balance_wallet_outlined,
      children: [
        _buildInfo('Phương thức', payment.displayMethod),
        _buildInfo('Số tiền', _formatMoney(payment.amount)),
        _buildInfo(
          'Mã tham chiếu',
          payment.transactionCode.isEmpty
              ? 'Không có'
              : payment.transactionCode,
        ),
        _buildInfo('Ghi chú', payment.note.isEmpty ? 'Không có' : payment.note),
        _buildInfo('Thời gian tạo', _formatDateTime(payment.createdAt)),
      ],
    );
  }

  // =====================================================
  // THÔNG TIN XÁC NHẬN
  // =====================================================

  Widget _buildConfirmationInformation(PaymentModel payment) {
    return _buildSection(
      title: 'Thông tin xác nhận',
      icon: Icons.verified_outlined,
      children: [
        _buildInfo('Trạng thái', payment.displayStatus),
        _buildInfo('Người tạo', payment.createdBy),
        _buildInfo('Người xác nhận', payment.confirmedBy ?? 'Chưa xác nhận'),
        _buildInfo('Thời gian xác nhận', _formatDateTime(payment.confirmedAt)),
      ],
    );
  }

  // =====================================================
  // SECTION
  // =====================================================

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF28A879)),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF173F35),
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const Divider(height: 25),
          ...children,
        ],
      ),
    );
  }

  // =====================================================
  // DÒNG THÔNG TIN
  // =====================================================

  Widget _buildInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // BADGE TRẠNG THÁI
  // =====================================================

  Widget _buildStatusBadge(PaymentModel payment) {
    Color color;
    Color background;

    switch (payment.status) {
      case PaymentStatus.pending:
        color = Colors.orange.shade800;
        background = Colors.orange.shade50;
        break;

      case PaymentStatus.confirmed:
        color = Colors.green.shade800;
        background = Colors.green.shade50;
        break;

      case PaymentStatus.rejected:
        color = Colors.red.shade800;
        background = Colors.red.shade50;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        payment.displayStatus,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // =====================================================
  // NÚT THAO TÁC
  // =====================================================

  Widget _buildActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isProcessing ? null : _confirmPayment,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Xác nhận đã nhận tiền'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF173F35),
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isProcessing ? null : _rejectPayment,
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Từ chối giao dịch'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ),
        if (_isProcessing) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
      ],
    );
  }

  // =====================================================
  // LỖI
  // =====================================================

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 50),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Không tìm thấy giao dịch.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadPayment,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
