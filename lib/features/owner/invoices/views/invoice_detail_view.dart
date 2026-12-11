import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/invoices/viewmodels/invoice_view_model.dart';

import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/payments/viewmodels/payment_view_model.dart';
import 'package:roomease/features/owner/payments/views/payment_detail_view.dart';

class InvoiceDetailView extends StatefulWidget {
  final String invoiceId;

  const InvoiceDetailView({super.key, required this.invoiceId});

  @override
  State<InvoiceDetailView> createState() => _InvoiceDetailViewState();
}

class _InvoiceDetailViewState extends State<InvoiceDetailView> {
  late final InvoiceViewModel _viewModel;
  late final PaymentViewModel _paymentViewModel;

  late Future<InvoiceModel?> _invoiceFuture;
  late Stream<List<PaymentModel>> _paymentStream;

  @override
  void initState() {
    super.initState();

    _viewModel = InvoiceViewModel();
    _paymentViewModel = PaymentViewModel();

    _loadInvoice();

    // Theo dõi lịch sử thanh toán theo hóa đơn.
    _paymentStream = _paymentViewModel.watchPaymentsByInvoice(widget.invoiceId);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _paymentViewModel.dispose();
    super.dispose();
  }

  void _loadInvoice() {
    _invoiceFuture = _viewModel.getInvoiceById(widget.invoiceId);
  }

  String _formatCurrency(int amount) {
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

  String _formatNumber(double value) {
    return value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 2);
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return 'Chưa có thông tin';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute - $day/$month/${date.year}';
  }

  ({String label, Color color}) _getStatusInfo(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.unpaid:
        return (label: 'Chưa thanh toán', color: const Color(0xFFE69A27));

      case InvoiceStatus.partial:
        return (label: 'Thanh toán một phần', color: const Color(0xFF2878C8));

      case InvoiceStatus.paid:
        return (label: 'Đã thanh toán', color: const Color(0xFF28A879));

      case InvoiceStatus.overdue:
        return (label: 'Quá hạn', color: const Color(0xFFD94B4B));

      case InvoiceStatus.cancelled:
        return (label: 'Đã hủy', color: Colors.grey);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _loadInvoice();

      // Làm mới cả luồng lịch sử thanh toán.
      _paymentStream = _paymentViewModel.watchPaymentsByInvoice(
        widget.invoiceId,
      );
    });

    await _invoiceFuture;
  }

  // =====================================================
  // ĐI ĐẾN CHI TIẾT GIAO DỊCH
  // =====================================================

  Future<void> _openPaymentDetail(PaymentModel payment) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentDetailView(paymentId: payment.id),
      ),
    );

    if (!mounted) return;

    setState(() {
      _loadInvoice();
      _paymentStream = _paymentViewModel.watchPaymentsByInvoice(
        widget.invoiceId,
      );
    });
  }

  // =====================================================
  // CHỈNH SỬA HÓA ĐƠN
  // =====================================================

  Future<void> _editInvoice(InvoiceModel invoice) async {
    if (invoice.paidAmount > 0 || invoice.isCancelled) {
      _showMessage(
        'Không thể chỉnh sửa hóa đơn đã thanh toán hoặc đã hủy.',
        isError: true,
      );
      return;
    }

    final updatedInvoice = await showDialog<InvoiceModel>(
      context: context,
      builder: (_) => _EditInvoiceDialog(invoice: invoice),
    );

    if (updatedInvoice == null || !mounted) return;

    final success = await _viewModel.updateInvoice(updatedInvoice);

    if (!mounted) return;

    if (success) {
      setState(_loadInvoice);
      _showMessage('Cập nhật hóa đơn thành công.');
    } else {
      _showMessage(
        _viewModel.errorMessage ?? 'Không thể cập nhật hóa đơn.',
        isError: true,
      );
    }
  }

  // =====================================================
  // HỦY HÓA ĐƠN
  // =====================================================

  Future<void> _cancelInvoice(InvoiceModel invoice) async {
    if (invoice.paidAmount > 0 || invoice.isCancelled) {
      _showMessage(
        'Không thể hủy hóa đơn đã thanh toán hoặc đã hủy.',
        isError: true,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xác nhận hủy hóa đơn'),
          content: Text(
            'Bạn có chắc muốn hủy hóa đơn ${invoice.invoiceCode} không? '
            'Hóa đơn sẽ được giữ lại trong hệ thống với trạng thái đã hủy.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Không'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD94B4B),
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Xác nhận hủy'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final success = await _viewModel.cancelInvoice(invoice.id);

    if (!mounted) return;

    if (success) {
      setState(_loadInvoice);
      _showMessage('Đã hủy hóa đơn.');
    } else {
      _showMessage(
        _viewModel.errorMessage ?? 'Không thể hủy hóa đơn.',
        isError: true,
      );
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? const Color(0xFFD94B4B)
            : const Color(0xFF173F35),
      ),
    );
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
          'Chi tiết hóa đơn',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF173F35),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Tải lại',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<InvoiceModel?>(
        future: _invoiceFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildError(AppErrorMessage.format(snapshot.error!));
          }

          final invoice = snapshot.data;

          if (invoice == null) {
            return _buildNotFound();
          }

          return _buildContent(invoice);
        },
      ),
    );
  }

  // =====================================================
  // NỘI DUNG CHI TIẾT HÓA ĐƠN
  // =====================================================

  Widget _buildContent(InvoiceModel invoice) {
    final statusInfo = _getStatusInfo(invoice.displayStatus);

    final canModify = invoice.paidAmount == 0 && !invoice.isCancelled;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // THÔNG TIN HÓA ĐƠN
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    color: Color(0xFF173F35),
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      invoice.invoiceCode,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Color(0xFF173F35),
                      ),
                    ),
                  ),
                  _statusBadge(statusInfo.label, statusInfo.color),
                ],
              ),
              const SizedBox(height: 16),
              _infoRow('Nhà trọ', invoice.propertyName),
              _infoRow('Phòng', invoice.roomName),
              _infoRow(
                'Người thuê',
                invoice.tenantNames.isEmpty
                    ? 'Chưa có thông tin'
                    : invoice.tenantNames.join(', '),
              ),
              _infoRow(
                'Kỳ hóa đơn',
                '${invoice.billingMonth}/${invoice.billingYear}',
              ),
              _infoRow('Hạn thanh toán', _formatDate(invoice.dueDate)),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // CHI TIẾT CÁC KHOẢN THU
        _sectionCard(
          title: 'Chi tiết các khoản thu',
          icon: Icons.receipt_outlined,
          children: [
            _amountRow('Tiền thuê phòng', invoice.rentAmount),
            const Divider(height: 20),

            _buildUtilitySection(
              title: 'Tiền điện',
              previous: invoice.electricityPrevious,
              current: invoice.electricityCurrent,
              used: invoice.electricityUsed,
              unitPrice: invoice.electricityUnitPrice,
              amount: invoice.electricityAmount,
              unit: 'kWh',
            ),

            const Divider(height: 20),

            _buildUtilitySection(
              title: 'Tiền nước',
              previous: invoice.waterPrevious,
              current: invoice.waterCurrent,
              used: invoice.waterUsed,
              unitPrice: invoice.waterUnitPrice,
              amount: invoice.waterAmount,
              unit: 'm³',
            ),

            const Divider(height: 20),

            _amountRow('Tổng tiền dịch vụ', invoice.serviceAmount),

            if (invoice.serviceItems.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...invoice.serviceItems.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.name} × ${_formatNumber(item.quantity)}',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        _formatCurrency(item.amount),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const Divider(height: 20),

            if (invoice.otherAmount > 0) ...[
              _amountRow(
                invoice.otherDescription.isEmpty
                    ? 'Khoản phát sinh'
                    : invoice.otherDescription,
                invoice.otherAmount,
              ),
              const Divider(height: 20),
            ],

            _amountRow(
              'TỔNG CỘNG',
              invoice.totalAmount,
              isBold: true,
              fontSize: 18,
            ),
          ],
        ),

        const SizedBox(height: 16),

        // THÔNG TIN THANH TOÁN
        _sectionCard(
          title: 'Thông tin thanh toán',
          icon: Icons.account_balance_wallet_outlined,
          children: [
            _amountRow('Tổng hóa đơn', invoice.totalAmount),
            _amountRow(
              'Đã thanh toán',
              invoice.paidAmount,
              valueColor: const Color(0xFF28A879),
            ),
            const Divider(height: 20),
            _amountRow(
              'Còn phải trả',
              invoice.remainingAmount,
              isBold: true,
              fontSize: 18,
              valueColor: invoice.remainingAmount > 0
                  ? const Color(0xFFD94B4B)
                  : const Color(0xFF28A879),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // LỊCH SỬ THANH TOÁN
        _buildPaymentHistory(),

        if (invoice.note.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          _sectionCard(
            title: 'Ghi chú',
            icon: Icons.notes_outlined,
            children: [
              Text(
                invoice.note,
                style: TextStyle(color: Colors.grey.shade700, height: 1.5),
              ),
            ],
          ),
        ],

        const SizedBox(height: 16),

        if (invoice.createdAt != null)
          Text(
            'Ngày tạo: ${_formatDate(invoice.createdAt!)}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),

        if (invoice.updatedAt != null)
          Text(
            'Cập nhật: ${_formatDate(invoice.updatedAt!)}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),

        if (canModify) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _editInvoice(invoice),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Chỉnh sửa'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF173F35),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _cancelInvoice(invoice),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Hủy hóa đơn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFD94B4B),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: 30),
      ],
    );
  }

  // =====================================================
  // LỊCH SỬ THANH TOÁN
  // =====================================================

  Widget _buildPaymentHistory() {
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
              const Icon(Icons.history, color: Color(0xFF28A879)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Lịch sử thanh toán',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF173F35),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Làm mới',
                onPressed: () {
                  setState(() {
                    _paymentStream = _paymentViewModel.watchPaymentsByInvoice(
                      widget.invoiceId,
                    );
                  });
                },
                icon: const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),

          const SizedBox(height: 12),

          StreamBuilder<List<PaymentModel>>(
            stream: _paymentStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (snapshot.hasError) {
                return _buildPaymentHistoryError(
                  AppErrorMessage.format(snapshot.error!),
                );
              }

              final payments = snapshot.data ?? [];

              if (payments.isEmpty) {
                return _buildEmptyPaymentHistory();
              }

              return Column(
                children: payments.map((payment) {
                  return _buildPaymentItem(payment);
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentItem(PaymentModel payment) {
    final Color statusColor;

    if (payment.isConfirmed) {
      statusColor = const Color(0xFF28A879);
    } else if (payment.isRejected) {
      statusColor = const Color(0xFFD94B4B);
    } else {
      statusColor = const Color(0xFFE69A27);
    }

    return InkWell(
      onTap: () => _openPaymentDetail(payment),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5EBE7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFF28A879).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    payment.isCash
                        ? Icons.payments_outlined
                        : Icons.account_balance_outlined,
                    color: const Color(0xFF173F35),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        payment.method == PaymentMethod.cash
                            ? 'Tiền mặt'
                            : 'Chuyển khoản',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF173F35),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Mã: ${payment.id}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),

                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),

            const Divider(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Số tiền',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                Text(
                  _formatCurrency(payment.amount),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF173F35),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Trạng thái',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                _statusBadge(payment.displayStatus, statusColor),
              ],
            ),

            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ngày tạo',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                Text(
                  _formatDateTime(payment.createdAt),
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),

            if (payment.transactionCode.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              _smallInfoRow('Mã chuyển khoản', payment.transactionCode),
            ],

            const SizedBox(height: 10),

            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Xem chi tiết',
                style: TextStyle(
                  color: const Color(0xFF173F35),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPaymentHistory() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 10),
          Text(
            'Chưa có giao dịch thanh toán.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentHistoryError(String error) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFD94B4B), size: 32),
          const SizedBox(height: 8),
          const Text(
            'Không thể tải lịch sử thanh toán.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // =====================================================
  // TIỆN ÍCH
  // =====================================================

  Widget _buildUtilitySection({
    required String title,
    required double previous,
    required double current,
    required double used,
    required int unitPrice,
    required int amount,
    required String unit,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xFF173F35),
          ),
        ),
        const SizedBox(height: 10),
        _smallInfoRow('Chỉ số cũ', '${_formatNumber(previous)} $unit'),
        _smallInfoRow('Chỉ số mới', '${_formatNumber(current)} $unit'),
        _smallInfoRow('Sử dụng', '${_formatNumber(used)} $unit'),
        _smallInfoRow('Đơn giá', _formatCurrency(unitPrice)),
        const SizedBox(height: 6),
        _amountRow('Thành tiền', amount),
      ],
    );
  }

  Widget _sectionCard({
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
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Color(0xFF173F35),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountRow(
    String label,
    int amount, {
    bool isBold = false,
    double fontSize = 13,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: fontSize,
              color: isBold ? const Color(0xFF173F35) : Colors.grey.shade700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          _formatCurrency(amount),
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            fontSize: fontSize,
            color: valueColor ?? const Color(0xFF173F35),
          ),
        ),
      ],
    );
  }

  Widget _buildNotFound() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 56, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'Không tìm thấy hóa đơn.',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Không thể tải hóa đơn',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _refresh, child: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// HỘP THOẠI CHỈNH SỬA HÓA ĐƠN
// =========================================================

class _EditInvoiceDialog extends StatefulWidget {
  final InvoiceModel invoice;

  const _EditInvoiceDialog({required this.invoice});

  @override
  State<_EditInvoiceDialog> createState() => _EditInvoiceDialogState();
}

class _EditInvoiceDialogState extends State<_EditInvoiceDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _rentController;
  late final TextEditingController _electricityPreviousController;
  late final TextEditingController _electricityCurrentController;
  late final TextEditingController _electricityPriceController;
  late final TextEditingController _waterPreviousController;
  late final TextEditingController _waterCurrentController;
  late final TextEditingController _waterPriceController;
  late final TextEditingController _otherDescriptionController;
  late final TextEditingController _otherAmountController;
  late final TextEditingController _noteController;

  late DateTime _dueDate;

  @override
  void initState() {
    super.initState();

    final invoice = widget.invoice;

    _rentController = TextEditingController(
      text: invoice.rentAmount.toString(),
    );

    _electricityPreviousController = TextEditingController(
      text: invoice.electricityPrevious.toString(),
    );

    _electricityCurrentController = TextEditingController(
      text: invoice.electricityCurrent.toString(),
    );

    _electricityPriceController = TextEditingController(
      text: invoice.electricityUnitPrice.toString(),
    );

    _waterPreviousController = TextEditingController(
      text: invoice.waterPrevious.toString(),
    );

    _waterCurrentController = TextEditingController(
      text: invoice.waterCurrent.toString(),
    );

    _waterPriceController = TextEditingController(
      text: invoice.waterUnitPrice.toString(),
    );

    _otherDescriptionController = TextEditingController(
      text: invoice.otherDescription,
    );

    _otherAmountController = TextEditingController(
      text: invoice.otherAmount.toString(),
    );

    _noteController = TextEditingController(text: invoice.note);

    _dueDate = invoice.dueDate;
  }

  @override
  void dispose() {
    _rentController.dispose();
    _electricityPreviousController.dispose();
    _electricityCurrentController.dispose();
    _electricityPriceController.dispose();
    _waterPreviousController.dispose();
    _waterCurrentController.dispose();
    _waterPriceController.dispose();
    _otherDescriptionController.dispose();
    _otherAmountController.dispose();
    _noteController.dispose();

    super.dispose();
  }

  int? _readInt(TextEditingController controller) {
    return int.tryParse(controller.text.trim());
  }

  double? _readDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim().replaceAll(',', '.'));
  }

  String? _validateInt(String? value) {
    final number = int.tryParse(value?.trim() ?? '');

    if (number == null || number < 0) {
      return 'Nhập số nguyên không âm';
    }

    return null;
  }

  String? _validateDouble(String? value) {
    final number = double.tryParse((value ?? '').trim().replaceAll(',', '.'));

    if (number == null || !number.isFinite || number < 0) {
      return 'Nhập số không âm hợp lệ';
    }

    return null;
  }

  Future<void> _selectDueDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (selected != null && mounted) {
      setState(() {
        _dueDate = selected;
      });
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final rent = _readInt(_rentController);
    final electricityPrevious = _readDouble(_electricityPreviousController);
    final electricityCurrent = _readDouble(_electricityCurrentController);
    final electricityPrice = _readInt(_electricityPriceController);

    final waterPrevious = _readDouble(_waterPreviousController);

    final waterCurrent = _readDouble(_waterCurrentController);

    final waterPrice = _readInt(_waterPriceController);
    final otherAmount = _readInt(_otherAmountController);

    if (rent == null ||
        electricityPrevious == null ||
        electricityCurrent == null ||
        electricityPrice == null ||
        waterPrevious == null ||
        waterCurrent == null ||
        waterPrice == null ||
        otherAmount == null) {
      return;
    }

    if (!electricityPrevious.isFinite ||
        !electricityCurrent.isFinite ||
        !waterPrevious.isFinite ||
        !waterCurrent.isFinite) {
      _showValidationError('Chỉ số điện nước không hợp lệ.');
      return;
    }

    if (electricityCurrent < electricityPrevious) {
      _showValidationError('Chỉ số điện mới phải lớn hơn hoặc bằng chỉ số cũ.');
      return;
    }

    if (waterCurrent < waterPrevious) {
      _showValidationError('Chỉ số nước mới phải lớn hơn hoặc bằng chỉ số cũ.');
      return;
    }

    final electricityAmount =
        ((electricityCurrent - electricityPrevious) * electricityPrice).round();

    final waterAmount = ((waterCurrent - waterPrevious) * waterPrice).round();

    // Giữ nguyên danh sách dịch vụ hiện tại.
    final serviceAmount = widget.invoice.serviceItems.fold<int>(
      0,
      (total, item) => total + item.amount,
    );

    final totalAmount = InvoiceModel.calculateTotal(
      rentAmount: rent,
      electricityAmount: electricityAmount,
      waterAmount: waterAmount,
      serviceAmount: serviceAmount,
      otherAmount: otherAmount,
    );

    final updatedInvoice = widget.invoice.copyWith(
      dueDate: _dueDate,
      rentAmount: rent,
      electricityPrevious: electricityPrevious,
      electricityCurrent: electricityCurrent,
      electricityUnitPrice: electricityPrice,
      electricityAmount: electricityAmount,
      waterPrevious: waterPrevious,
      waterCurrent: waterCurrent,
      waterUnitPrice: waterPrice,
      waterAmount: waterAmount,
      serviceAmount: serviceAmount,
      totalAmount: totalAmount,
      otherDescription: _otherDescriptionController.text.trim(),
      otherAmount: otherAmount,
      note: _noteController.text.trim(),
    );

    Navigator.pop(context, updatedInvoice);
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Chỉnh sửa hóa đơn'),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hạn thanh toán',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),

                OutlinedButton.icon(
                  onPressed: _selectDueDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    '${_dueDate.day.toString().padLeft(2, '0')}/'
                    '${_dueDate.month.toString().padLeft(2, '0')}/'
                    '${_dueDate.year}',
                  ),
                ),

                const SizedBox(height: 16),

                const Text(
                  'Tiền phòng',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),

                _numberField(
                  label: 'Tiền thuê phòng (đ)',
                  controller: _rentController,
                  validator: _validateInt,
                ),

                const Text(
                  'Chỉ số điện',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),

                _numberField(
                  label: 'Chỉ số điện cũ',
                  controller: _electricityPreviousController,
                  validator: _validateDouble,
                ),

                _numberField(
                  label: 'Chỉ số điện mới',
                  controller: _electricityCurrentController,
                  validator: _validateDouble,
                ),

                _numberField(
                  label: 'Đơn giá điện (đ/kWh)',
                  controller: _electricityPriceController,
                  validator: _validateInt,
                ),

                const Text(
                  'Chỉ số nước',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),

                _numberField(
                  label: 'Chỉ số nước cũ',
                  controller: _waterPreviousController,
                  validator: _validateDouble,
                ),

                _numberField(
                  label: 'Chỉ số nước mới',
                  controller: _waterCurrentController,
                  validator: _validateDouble,
                ),

                _numberField(
                  label: 'Đơn giá nước (đ/m³)',
                  controller: _waterPriceController,
                  validator: _validateInt,
                ),

                const Text(
                  'Khoản phát sinh',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),

                TextFormField(
                  controller: _otherDescriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Tên khoản phát sinh',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 12),

                _numberField(
                  label: 'Số tiền phát sinh (đ)',
                  controller: _otherAmountController,
                  validator: _validateInt,
                ),

                const Text(
                  'Ghi chú',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),

                TextFormField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Nhập ghi chú...',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Lưu ý: Danh sách dịch vụ hiện tại được giữ nguyên khi chỉnh sửa.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Đóng'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF173F35),
          ),
          child: const Text('Lưu thay đổi'),
        ),
      ],
    );
  }
}
