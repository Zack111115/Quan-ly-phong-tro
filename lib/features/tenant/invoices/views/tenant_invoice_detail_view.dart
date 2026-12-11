import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/payments/views/payment_form_view.dart';
import 'package:roomease/features/tenant/invoices/viewmodels/tenant_invoice_view_model.dart';
import 'package:roomease/features/tenant/payments/viewmodels/tenant_payment_view_model.dart';
import 'package:roomease/features/tenant/payments/views/tenant_payment_detail_view.dart';
import 'package:roomease/features/tenant/shared/tenant_formatters.dart';

class TenantInvoiceDetailView extends StatefulWidget {
  final String invoiceId;
  final InvoiceModel? initialInvoice;
  final String currentLanguage;

  const TenantInvoiceDetailView({
    super.key,
    required this.invoiceId,
    this.initialInvoice,
    this.currentLanguage = 'vi',
  });

  @override
  State<TenantInvoiceDetailView> createState() =>
      _TenantInvoiceDetailViewState();
}

class _TenantInvoiceDetailViewState extends State<TenantInvoiceDetailView> {
  late final TenantInvoiceViewModel _invoiceViewModel;
  late final TenantPaymentViewModel _paymentViewModel;
  late final Stream<InvoiceModel?> _invoiceStream;
  late final Stream<List<PaymentModel>> _paymentsStream;

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _invoiceViewModel = TenantInvoiceViewModel();
    _paymentViewModel = TenantPaymentViewModel();
    _invoiceStream = _invoiceViewModel.watchInvoiceById(widget.invoiceId);
    _paymentsStream = _paymentViewModel.watchPaymentsByInvoice(
      widget.invoiceId,
    );
  }

  @override
  void dispose() {
    _invoiceViewModel.dispose();
    _paymentViewModel.dispose();
    super.dispose();
  }

  ({String label, Color color}) _getStatusInfo(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.unpaid:
        return (
          label: _isVi ? 'Chưa thanh toán' : 'Unpaid',
          color: AppColors.pending,
        );
      case InvoiceStatus.partial:
        return (
          label: _isVi ? 'Thanh toán một phần' : 'Partial',
          color: AppColors.occupied,
        );
      case InvoiceStatus.paid:
        return (
          label: _isVi ? 'Đã thanh toán' : 'Paid',
          color: AppColors.available,
        );
      case InvoiceStatus.overdue:
        return (label: _isVi ? 'Quá hạn' : 'Overdue', color: AppColors.overdue);
      case InvoiceStatus.cancelled:
        return (
          label: _isVi ? 'Đã hủy' : 'Cancelled',
          color: AppColors.inactive,
        );
    }
  }

  ({String label, Color color}) _getPaymentStatusInfo(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.confirmed:
        return (
          label: _isVi ? 'Đã xác nhận' : 'Confirmed',
          color: AppColors.available,
        );
      case PaymentStatus.rejected:
        return (
          label: _isVi ? 'Bị từ chối' : 'Rejected',
          color: AppColors.overdue,
        );
      case PaymentStatus.pending:
        return (
          label: _isVi ? 'Chờ xác nhận' : 'Pending',
          color: AppColors.pending,
        );
    }
  }

  Future<void> _openPaymentForm(InvoiceModel invoice, int pendingAmount) async {
    await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentFormView(
          invoice: invoice,
          currentLanguage: widget.currentLanguage,
          pendingAmount: pendingAmount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Chi tiết hóa đơn' : 'Invoice details',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface,
      ),
      body: StreamBuilder<InvoiceModel?>(
        stream: _invoiceStream,
        initialData: widget.initialInvoice,
        builder: (context, invoiceSnapshot) {
          if (invoiceSnapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AppErrorMessage.format(
                    invoiceSnapshot.error!,
                    isVietnamese: _isVi,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (invoiceSnapshot.connectionState == ConnectionState.waiting &&
              invoiceSnapshot.data == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final invoice = invoiceSnapshot.data;
          if (invoice == null) {
            return Center(
              child: Text(
                _isVi ? 'Không tìm thấy hóa đơn.' : 'Invoice not found.',
              ),
            );
          }

          return StreamBuilder<List<PaymentModel>>(
            stream: _paymentsStream,
            builder: (context, paymentSnapshot) {
              final payments = paymentSnapshot.data ?? const <PaymentModel>[];
              final pendingAmount = payments
                  .where((p) => p.isPending)
                  .fold<int>(0, (sum, p) => sum + p.amount);

              return _buildContent(
                invoice: invoice,
                payments: payments,
                pendingAmount: pendingAmount,
                paymentsLoading:
                    paymentSnapshot.connectionState ==
                        ConnectionState.waiting &&
                    !paymentSnapshot.hasData,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildContent({
    required InvoiceModel invoice,
    required List<PaymentModel> payments,
    required int pendingAmount,
    required bool paymentsLoading,
  }) {
    final statusInfo = _getStatusInfo(invoice.displayStatus);
    final canPay = !invoice.isCancelled && invoice.remainingAmount > 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildHeaderCard(invoice, statusInfo.label, statusInfo.color),
        const SizedBox(height: 16),
        _buildBreakdownCard(invoice),
        const SizedBox(height: 16),
        _buildPaymentSummaryCard(invoice, pendingAmount),
        if (canPay) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _openPaymentForm(invoice, pendingAmount),
              icon: const Icon(Icons.payments_outlined),
              label: Text(_isVi ? 'Thanh toán hóa đơn' : 'Pay this invoice'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildPaymentHistoryCard(payments, paymentsLoading),
        if (invoice.note.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          _sectionCard(
            title: _isVi ? 'Ghi chú' : 'Notes',
            icon: Icons.notes_outlined,
            children: [
              Text(
                invoice.note,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildHeaderCard(
    InvoiceModel invoice,
    String statusLabel,
    Color statusColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  invoice.invoiceCode,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _infoRow(_isVi ? 'Nhà trọ' : 'Property', invoice.propertyName),
          _infoRow(_isVi ? 'Phòng' : 'Room', invoice.roomName),
          _infoRow(
            _isVi ? 'Kỳ hóa đơn' : 'Billing period',
            '${invoice.billingMonth}/${invoice.billingYear}',
          ),
          _infoRow(
            _isVi ? 'Hạn thanh toán' : 'Due date',
            TenantFormatters.formatDate(invoice.dueDate),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownCard(InvoiceModel invoice) {
    return _sectionCard(
      title: _isVi ? 'Chi tiết các khoản thu' : 'Charges breakdown',
      icon: Icons.receipt_outlined,
      children: [
        _amountRow(_isVi ? 'Tiền thuê phòng' : 'Room rent', invoice.rentAmount),
        const Divider(height: 20),
        _utilityRow(
          title: _isVi ? 'Tiền điện' : 'Electricity',
          previous: invoice.electricityPrevious,
          current: invoice.electricityCurrent,
          used: invoice.electricityUsed,
          unitPrice: invoice.electricityUnitPrice,
          amount: invoice.electricityAmount,
          unit: 'kWh',
        ),
        const Divider(height: 20),
        _utilityRow(
          title: _isVi ? 'Tiền nước' : 'Water',
          previous: invoice.waterPrevious,
          current: invoice.waterCurrent,
          used: invoice.waterUsed,
          unitPrice: invoice.waterUnitPrice,
          amount: invoice.waterAmount,
          unit: 'm³',
        ),
        const Divider(height: 20),
        _amountRow(_isVi ? 'Tiền dịch vụ' : 'Services', invoice.serviceAmount),
        if (invoice.serviceItems.isNotEmpty) ...[
          const SizedBox(height: 6),
          ...invoice.serviceItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.name} × ${TenantFormatters.formatNumber(item.quantity)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    TenantFormatters.formatCurrency(item.amount),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (invoice.otherAmount > 0) ...[
          const Divider(height: 20),
          _amountRow(
            invoice.otherDescription.isEmpty
                ? (_isVi ? 'Khoản phát sinh' : 'Other charges')
                : invoice.otherDescription,
            invoice.otherAmount,
          ),
        ],
        const Divider(height: 22),
        _amountRow(
          _isVi ? 'TỔNG CỘNG' : 'TOTAL',
          invoice.totalAmount,
          isBold: true,
          fontSize: 17,
          valueColor: AppColors.primary,
        ),
      ],
    );
  }

  Widget _buildPaymentSummaryCard(InvoiceModel invoice, int pendingAmount) {
    return _sectionCard(
      title: _isVi ? 'Tình trạng thanh toán' : 'Payment summary',
      icon: Icons.account_balance_wallet_outlined,
      children: [
        _amountRow(
          _isVi ? 'Tổng hóa đơn' : 'Total amount',
          invoice.totalAmount,
        ),
        const SizedBox(height: 6),
        _amountRow(
          _isVi ? 'Đã xác nhận' : 'Confirmed paid',
          invoice.paidAmount,
          valueColor: AppColors.available,
        ),
        if (pendingAmount > 0) ...[
          const SizedBox(height: 6),
          _amountRow(
            _isVi ? 'Đang chờ xác nhận' : 'Pending approval',
            pendingAmount,
            valueColor: AppColors.pending,
          ),
        ],
        const Divider(height: 20),
        _amountRow(
          _isVi ? 'Còn phải trả' : 'Remaining balance',
          invoice.remainingAmount,
          isBold: true,
          fontSize: 17,
          valueColor: invoice.remainingAmount > 0
              ? AppColors.overdue
              : AppColors.available,
        ),
      ],
    );
  }

  Widget _buildPaymentHistoryCard(List<PaymentModel> payments, bool isLoading) {
    return _sectionCard(
      title: _isVi ? 'Phiếu thanh toán của hóa đơn' : 'Payment requests',
      icon: Icons.history,
      children: [
        if (isLoading)
          const Center(child: CircularProgressIndicator())
        else if (payments.isEmpty)
          Text(
            _isVi
                ? 'Chưa có phiếu thanh toán nào cho hóa đơn này.'
                : 'No payment requests yet for this invoice.',
            style: const TextStyle(color: AppColors.textSecondary),
          )
        else
          ...payments.map((payment) {
            final info = _getPaymentStatusInfo(payment.status);
            final methodLabel = payment.isBankTransfer
                ? (_isVi ? 'Chuyển khoản' : 'Bank transfer')
                : (_isVi ? 'Tiền mặt' : 'Cash');

            return InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TenantPaymentDetailView(
                      paymentId: payment.id,
                      initialPayment: payment,
                      currentLanguage: widget.currentLanguage,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.payments_outlined, color: info.color, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            TenantFormatters.formatCurrency(payment.amount),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '$methodLabel • ${TenantFormatters.formatDateTime(payment.createdAt)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: info.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        info.label,
                        style: TextStyle(
                          color: info.color,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _utilityRow({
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
        _amountRow(title, amount),
        const SizedBox(height: 4),
        Text(
          '${TenantFormatters.formatNumber(previous)} → ${TenantFormatters.formatNumber(current)} '
          '(${TenantFormatters.formatNumber(used)} $unit × ${TenantFormatters.formatCurrency(unitPrice)})',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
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
    double fontSize = 14,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Text(
          TenantFormatters.formatCurrency(amount),
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    );
  }
}
