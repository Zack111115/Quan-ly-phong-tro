import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/features/admin/operations/viewmodels/admin_transactions_view_model.dart';
import 'package:roomease/features/admin/shared/admin_formatters.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';

/// Màn hình Giám sát Hóa đơn & Giao dịch toàn hệ thống cho Admin.
class AdminTransactionsView extends StatefulWidget {
  final String currentLanguage;
  final AdminTransactionsViewModel? viewModel;

  const AdminTransactionsView({
    super.key,
    required this.currentLanguage,
    this.viewModel,
  });

  @override
  State<AdminTransactionsView> createState() => _AdminTransactionsViewState();
}

class _AdminTransactionsViewState extends State<AdminTransactionsView> {
  late final AdminTransactionsViewModel _viewModel;
  late final bool _ownsViewModel;
  final TextEditingController _searchController = TextEditingController();
  int _subTab = 0; // 0 = Giao dịch, 1 = Hóa đơn

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _ownsViewModel = false;
    } else {
      _viewModel = AdminTransactionsViewModel();
      _ownsViewModel = true;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        return Column(
          children: [
            _buildSummaryCard(),
            _buildControls(),
            const Divider(height: 1),
            Expanded(
              child: _subTab == 0 ? _buildPaymentsList() : _buildInvoicesList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryMetric(
              label: _isVi ? 'Đã xác nhận' : 'Confirmed',
              value: AdminFormatters.formatShortCurrency(
                _viewModel.confirmedPaymentAmount,
                isVi: _isVi,
              ),
              color: AppColors.available,
            ),
          ),
          Expanded(
            child: _SummaryMetric(
              label: _isVi ? 'Chờ duyệt' : 'Pending',
              value: AdminFormatters.formatShortCurrency(
                _viewModel.pendingPaymentAmount,
                isVi: _isVi,
              ),
              color: Colors.orange,
            ),
          ),
          Expanded(
            child: _SummaryMetric(
              label: _isVi ? 'Còn công nợ' : 'Debt',
              value: AdminFormatters.formatShortCurrency(
                _viewModel.outstandingInvoiceAmount,
                isVi: _isVi,
              ),
              color: AppColors.overdue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Column(
        children: [
          SegmentedButton<int>(
            segments: [
              ButtonSegment<int>(
                value: 0,
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: Text(
                  _isVi
                      ? 'Giao dịch (${_viewModel.allPayments.length})'
                      : 'Payments (${_viewModel.allPayments.length})',
                ),
              ),
              ButtonSegment<int>(
                value: 1,
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: Text(
                  _isVi
                      ? 'Hóa đơn (${_viewModel.allInvoices.length})'
                      : 'Invoices (${_viewModel.allInvoices.length})',
                ),
              ),
            ],
            selected: {_subTab},
            onSelectionChanged: (selection) {
              setState(() => _subTab = selection.first);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            onChanged: _viewModel.setSearchQuery,
            decoration: InputDecoration(
              hintText: _isVi
                  ? 'Tìm theo mã hóa đơn, nhà trọ, phòng, người thuê...'
                  : 'Search by invoice code, property, room, tenant...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _viewModel.searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        _viewModel.setSearchQuery('');
                      },
                      icon: const Icon(Icons.clear),
                    )
                  : null,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _subTab == 0
                  ? [
                      _paymentChip('all', _isVi ? 'Tất cả' : 'All'),
                      _paymentChip(
                        'confirmed',
                        _isVi ? 'Đã xác nhận' : 'Confirmed',
                      ),
                      _paymentChip('pending', _isVi ? 'Chờ duyệt' : 'Pending'),
                      _paymentChip('rejected', _isVi ? 'Từ chối' : 'Rejected'),
                    ]
                  : [
                      _invoiceChip('all', _isVi ? 'Tất cả' : 'All'),
                      _invoiceChip('unpaid', _isVi ? 'Chưa thu' : 'Unpaid'),
                      _invoiceChip('partial', _isVi ? 'Một phần' : 'Partial'),
                      _invoiceChip('overdue', _isVi ? 'Quá hạn' : 'Overdue'),
                      _invoiceChip('paid', _isVi ? 'Đã thu' : 'Paid'),
                      _invoiceChip('cancelled', _isVi ? 'Đã hủy' : 'Cancelled'),
                    ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentChip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _viewModel.paymentStatusFilter == value,
        onSelected: (_) => _viewModel.setPaymentStatusFilter(value),
      ),
    );
  }

  Widget _invoiceChip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _viewModel.invoiceStatusFilter == value,
        onSelected: (_) => _viewModel.setInvoiceStatusFilter(value),
      ),
    );
  }

  Widget _buildPaymentsList() {
    if (_viewModel.isLoading && _viewModel.allPayments.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_viewModel.errorMessage != null && _viewModel.allPayments.isEmpty) {
      return _buildError();
    }

    final payments = _viewModel.filteredPayments;
    if (payments.isEmpty) {
      return Center(
        child: Text(
          _isVi ? 'Không có giao dịch nào.' : 'No payments found.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _viewModel.refresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: payments.length,
        itemBuilder: (context, index) => _buildPaymentCard(payments[index]),
      ),
    );
  }

  Widget _buildPaymentCard(PaymentModel payment) {
    final statusColor = switch (payment.status) {
      PaymentStatus.confirmed => AppColors.available,
      PaymentStatus.pending => Colors.orange,
      PaymentStatus.rejected => AppColors.overdue,
    };

    final statusText = switch (payment.status) {
      PaymentStatus.confirmed => _isVi ? 'Đã xác nhận' : 'Confirmed',
      PaymentStatus.pending => _isVi ? 'Chờ duyệt' : 'Pending',
      PaymentStatus.rejected => _isVi ? 'Từ chối' : 'Rejected',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 0,
      color: AppColors.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.14),
          child: Icon(
            payment.method == PaymentMethod.cash
                ? Icons.payments_outlined
                : Icons.account_balance_outlined,
            color: statusColor,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                payment.invoiceCode.isEmpty ? payment.id : payment.invoiceCode,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Text(
              AdminFormatters.formatCurrency(payment.amount),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${payment.propertyName} • ${payment.roomName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AdminFormatters.formatDateTime(payment.createdAt),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        onTap: () => _showPaymentDetail(payment, statusText, statusColor),
      ),
    );
  }

  Widget _buildInvoicesList() {
    if (_viewModel.isLoading && _viewModel.allInvoices.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_viewModel.errorMessage != null && _viewModel.allInvoices.isEmpty) {
      return _buildError();
    }

    final invoices = _viewModel.filteredInvoices;
    if (invoices.isEmpty) {
      return Center(
        child: Text(
          _isVi ? 'Không có hóa đơn nào.' : 'No invoices found.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _viewModel.refresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: invoices.length,
        itemBuilder: (context, index) => _buildInvoiceCard(invoices[index]),
      ),
    );
  }

  Widget _buildInvoiceCard(InvoiceModel invoice) {
    final displayStatus = invoice.displayStatus;
    final statusColor = switch (displayStatus) {
      InvoiceStatus.paid => AppColors.available,
      InvoiceStatus.partial => Colors.orange,
      InvoiceStatus.overdue => AppColors.overdue,
      InvoiceStatus.unpaid => AppColors.primary,
      InvoiceStatus.cancelled => AppColors.textSecondary,
    };

    final statusText = switch (displayStatus) {
      InvoiceStatus.paid => _isVi ? 'Đã thanh toán' : 'Paid',
      InvoiceStatus.partial => _isVi ? 'Thanh toán 1 phần' : 'Partial',
      InvoiceStatus.overdue => _isVi ? 'Quá hạn' : 'Overdue',
      InvoiceStatus.unpaid => _isVi ? 'Chưa thanh toán' : 'Unpaid',
      InvoiceStatus.cancelled => _isVi ? 'Đã hủy' : 'Cancelled',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 0,
      color: AppColors.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.14),
          child: Icon(Icons.receipt_long_outlined, color: statusColor),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                invoice.invoiceCode,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Text(
              AdminFormatters.formatCurrency(invoice.totalAmount),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${invoice.propertyName} • ${invoice.roomName} • ${invoice.billingMonth}/${invoice.billingYear}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (invoice.remainingAmount > 0 && !invoice.isCancelled)
                    Expanded(
                      child: Text(
                        _isVi
                            ? 'Còn nợ: ${AdminFormatters.formatCurrency(invoice.remainingAmount)}'
                            : 'Due: ${AdminFormatters.formatCurrency(invoice.remainingAmount)}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.overdue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: Text(
                        _isVi
                            ? 'Hạn: ${AdminFormatters.formatDate(invoice.dueDate)}'
                            : 'Due: ${AdminFormatters.formatDate(invoice.dueDate)}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        onTap: () => _showInvoiceDetail(invoice, statusText, statusColor),
      ),
    );
  }

  void _showPaymentDetail(
    PaymentModel payment,
    String statusText,
    Color statusColor,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isVi ? 'Chi tiết giao dịch' : 'Payment Details',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: statusColor.withValues(alpha: 0.12),
                  ),
                ],
              ),
              const Divider(height: 20),
              _detailRow(
                _isVi ? 'Mã hóa đơn' : 'Invoice code',
                payment.invoiceCode,
              ),
              _detailRow(_isVi ? 'Nhà trọ' : 'Property', payment.propertyName),
              _detailRow(_isVi ? 'Phòng' : 'Room', payment.roomName),
              _detailRow(
                _isVi ? 'Người thuê' : 'Tenants',
                payment.tenantNames.join(', '),
              ),
              _detailRow(
                _isVi ? 'Số tiền' : 'Amount',
                AdminFormatters.formatCurrency(payment.amount),
              ),
              _detailRow(
                _isVi ? 'Phương thức' : 'Method',
                payment.method == PaymentMethod.cash
                    ? (_isVi ? 'Tiền mặt' : 'Cash')
                    : (_isVi ? 'Chuyển khoản' : 'Bank transfer'),
              ),
              if (payment.transactionCode.isNotEmpty)
                _detailRow(
                  _isVi ? 'Mã giao dịch' : 'Transaction ID',
                  payment.transactionCode,
                ),
              if (payment.note.isNotEmpty)
                _detailRow(_isVi ? 'Ghi chú' : 'Note', payment.note),
              _detailRow(
                _isVi ? 'Ngày tạo' : 'Created',
                AdminFormatters.formatDateTime(payment.createdAt),
              ),
              if (payment.confirmedAt != null)
                _detailRow(
                  _isVi ? 'Ngày xác nhận' : 'Confirmed',
                  AdminFormatters.formatDateTime(payment.confirmedAt),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInvoiceDetail(
    InvoiceModel invoice,
    String statusText,
    Color statusColor,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_isVi ? 'Hóa đơn' : 'Invoice'} ${invoice.invoiceCode}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: statusColor.withValues(alpha: 0.12),
                  ),
                ],
              ),
              const Divider(height: 20),
              _detailRow(_isVi ? 'Nhà trọ' : 'Property', invoice.propertyName),
              _detailRow(_isVi ? 'Phòng' : 'Room', invoice.roomName),
              _detailRow(
                _isVi ? 'Người thuê' : 'Tenants',
                invoice.tenantNames.join(', '),
              ),
              _detailRow(
                _isVi ? 'Kỳ hóa đơn' : 'Billing period',
                '${invoice.billingMonth}/${invoice.billingYear}',
              ),
              _detailRow(
                _isVi ? 'Hạn thanh toán' : 'Due date',
                AdminFormatters.formatDate(invoice.dueDate),
              ),
              const Divider(height: 20),
              _detailRow(
                _isVi ? 'Tiền phòng' : 'Rent',
                AdminFormatters.formatCurrency(invoice.rentAmount),
              ),
              _detailRow(
                _isVi ? 'Tiền điện' : 'Electricity',
                AdminFormatters.formatCurrency(invoice.electricityAmount),
              ),
              _detailRow(
                _isVi ? 'Tiền nước' : 'Water',
                AdminFormatters.formatCurrency(invoice.waterAmount),
              ),
              _detailRow(
                _isVi ? 'Dịch vụ' : 'Services',
                AdminFormatters.formatCurrency(invoice.serviceAmount),
              ),
              if (invoice.otherAmount > 0)
                _detailRow(
                  _isVi ? 'Phát sinh' : 'Other',
                  AdminFormatters.formatCurrency(invoice.otherAmount),
                ),
              const Divider(height: 20),
              _detailRow(
                _isVi ? 'Tổng cộng' : 'Total',
                AdminFormatters.formatCurrency(invoice.totalAmount),
              ),
              _detailRow(
                _isVi ? 'Đã thu' : 'Paid',
                AdminFormatters.formatCurrency(invoice.paidAmount),
              ),
              _detailRow(
                _isVi ? 'Còn lại' : 'Remaining',
                AdminFormatters.formatCurrency(invoice.remainingAmount),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '--' : value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_viewModel.errorMessage ?? 'Error'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _viewModel.refresh,
            icon: const Icon(Icons.refresh),
            label: Text(_isVi ? 'Thử lại' : 'Retry'),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
