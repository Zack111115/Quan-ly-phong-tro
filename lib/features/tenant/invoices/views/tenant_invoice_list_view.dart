import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/tenant/invoices/viewmodels/tenant_invoice_view_model.dart';
import 'package:roomease/features/tenant/invoices/views/tenant_invoice_detail_view.dart';
import 'package:roomease/features/tenant/shared/tenant_formatters.dart';

class TenantInvoiceListView extends StatefulWidget {
  final String currentLanguage;
  final String initialFilter;

  const TenantInvoiceListView({
    super.key,
    this.currentLanguage = 'vi',
    this.initialFilter = 'all',
  });

  @override
  State<TenantInvoiceListView> createState() => _TenantInvoiceListViewState();
}

class _TenantInvoiceListViewState extends State<TenantInvoiceListView> {
  late final TenantInvoiceViewModel _viewModel;
  late final Stream<List<InvoiceModel>> _invoicesStream;
  final TextEditingController _searchController = TextEditingController();

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = TenantInvoiceViewModel();
    _viewModel.setStatusFilter(widget.initialFilter);
    _invoicesStream = _viewModel.watchMyInvoices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  ({String label, Color color}) _statusInfo(InvoiceStatus status) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Hóa đơn của tôi' : 'My invoices',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface,
      ),
      body: StreamBuilder<List<InvoiceModel>>(
        stream: _invoicesStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildError(snapshot.error!);
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final allInvoices = snapshot.data ?? const [];

          return AnimatedBuilder(
            animation: _viewModel,
            builder: (context, _) {
              final filtered = _viewModel.filterInvoices(allInvoices);

              int unpaidCount = 0;
              int totalDebt = 0;
              for (final invoice in allInvoices) {
                if (!invoice.isCancelled && invoice.remainingAmount > 0) {
                  unpaidCount++;
                  totalDebt += invoice.remainingAmount;
                }
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSummaryCard(unpaidCount, totalDebt),
                  const SizedBox(height: 16),
                  _buildSearchBar(),
                  const SizedBox(height: 12),
                  _buildFilters(),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    _buildEmpty(allInvoices.isEmpty)
                  else
                    ...filtered.map(_buildInvoiceCard),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(int unpaidCount, int totalDebt) {
    final hasDebt = totalDebt > 0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: (hasDebt ? AppColors.overdue : AppColors.available)
                .withValues(alpha: 0.12),
            child: Icon(
              hasDebt
                  ? Icons.receipt_long_outlined
                  : Icons.check_circle_outline,
              color: hasDebt ? AppColors.overdue : AppColors.available,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isVi ? 'Công nợ hiện tại' : 'Current balance due',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  TenantFormatters.formatCurrency(totalDebt),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: hasDebt ? AppColors.overdue : AppColors.available,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isVi
                      ? '$unpaidCount hóa đơn chưa thanh toán đủ'
                      : '$unpaidCount unpaid invoices',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: _viewModel.setSearchQuery,
      decoration: InputDecoration(
        hintText: _isVi
            ? 'Tìm theo mã hóa đơn, kỳ (tháng/năm), phòng...'
            : 'Search invoice code, period, room...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _viewModel.searchQuery.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  _viewModel.setSearchQuery('');
                },
              ),
      ),
    );
  }

  Widget _buildFilters() {
    final filters = [
      ('all', _isVi ? 'Tất cả' : 'All'),
      ('unpaid', _isVi ? 'Chưa trả' : 'Unpaid'),
      ('partial', _isVi ? 'Một phần' : 'Partial'),
      ('overdue', _isVi ? 'Quá hạn' : 'Overdue'),
      ('paid', _isVi ? 'Đã trả' : 'Paid'),
      ('cancelled', _isVi ? 'Đã hủy' : 'Cancelled'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((item) {
          final selected = _viewModel.statusFilter == item.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(item.$2),
              selected: selected,
              onSelected: (_) => _viewModel.setStatusFilter(item.$1),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInvoiceCard(InvoiceModel invoice) {
    final statusInfo = _statusInfo(invoice.displayStatus);
    final canPay = !invoice.isCancelled && invoice.remainingAmount > 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TenantInvoiceDetailView(
                invoiceId: invoice.id,
                initialInvoice: invoice,
                currentLanguage: widget.currentLanguage,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      invoice.invoiceCode,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusInfo.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusInfo.label,
                      style: TextStyle(
                        color: statusInfo.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _isVi
                    ? 'Kỳ ${invoice.billingMonth}/${invoice.billingYear} • ${invoice.roomName}'
                    : 'Period ${invoice.billingMonth}/${invoice.billingYear} • ${invoice.roomName}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isVi
                    ? 'Hạn thanh toán: ${TenantFormatters.formatDate(invoice.dueDate)}'
                    : 'Due date: ${TenantFormatters.formatDate(invoice.dueDate)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isVi ? 'Tổng hóa đơn' : 'Total',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        TenantFormatters.formatCurrency(invoice.totalAmount),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _isVi ? 'Còn phải trả' : 'Remaining',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        TenantFormatters.formatCurrency(
                          invoice.remainingAmount,
                        ),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: canPay
                              ? AppColors.overdue
                              : AppColors.available,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(bool noInvoicesAtAll) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 56,
            color: AppColors.textSecondary.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),
          Text(
            noInvoicesAtAll
                ? (_isVi
                      ? 'Bạn chưa có hóa đơn nào.'
                      : 'You do not have any invoices yet.')
                : (_isVi
                      ? 'Không tìm thấy hóa đơn phù hợp.'
                      : 'No matching invoices found.'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          AppErrorMessage.format(error, isVietnamese: _isVi),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
