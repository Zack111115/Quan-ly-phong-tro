import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/tenant/payments/viewmodels/tenant_payment_view_model.dart';
import 'package:roomease/features/tenant/payments/views/tenant_payment_detail_view.dart';
import 'package:roomease/features/tenant/shared/tenant_formatters.dart';

class TenantPaymentListView extends StatefulWidget {
  final String currentLanguage;

  const TenantPaymentListView({super.key, this.currentLanguage = 'vi'});

  @override
  State<TenantPaymentListView> createState() => _TenantPaymentListViewState();
}

class _TenantPaymentListViewState extends State<TenantPaymentListView> {
  late final TenantPaymentViewModel _viewModel;
  late final Stream<List<PaymentModel>> _paymentsStream;
  final TextEditingController _searchController = TextEditingController();

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = TenantPaymentViewModel();
    _paymentsStream = _viewModel.watchMyPayments();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  ({String label, Color color}) _statusInfo(PaymentStatus status) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Lịch sử thanh toán' : 'Payment history',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface,
      ),
      body: StreamBuilder<List<PaymentModel>>(
        stream: _paymentsStream,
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

          final allPayments = snapshot.data ?? const [];

          return AnimatedBuilder(
            animation: _viewModel,
            builder: (context, _) {
              final filtered = _viewModel.filterPayments(allPayments);

              final confirmedTotal = allPayments
                  .where((p) => p.isConfirmed)
                  .fold<int>(0, (sum, p) => sum + p.amount);
              final pendingTotal = allPayments
                  .where((p) => p.isPending)
                  .fold<int>(0, (sum, p) => sum + p.amount);

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSummaryRow(confirmedTotal, pendingTotal),
                  const SizedBox(height: 16),
                  _buildSearchBar(),
                  const SizedBox(height: 12),
                  _buildFilters(),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    _buildEmpty(allPayments.isEmpty)
                  else
                    ...filtered.map(_buildPaymentCard),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSummaryRow(int confirmedTotal, int pendingTotal) {
    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            title: _isVi ? 'Đã xác nhận' : 'Confirmed',
            value: TenantFormatters.formatCurrency(confirmedTotal),
            color: AppColors.available,
            icon: Icons.check_circle_outline,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _summaryCard(
            title: _isVi ? 'Chờ xác nhận' : 'Pending',
            value: TenantFormatters.formatCurrency(pendingTotal),
            color: AppColors.pending,
            icon: Icons.hourglass_top_outlined,
          ),
        ),
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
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
            ? 'Tìm theo mã hóa đơn, phòng, mã giao dịch...'
            : 'Search invoice code, room, reference...',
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
      ('pending', _isVi ? 'Chờ xác nhận' : 'Pending'),
      ('confirmed', _isVi ? 'Đã xác nhận' : 'Confirmed'),
      ('rejected', _isVi ? 'Bị từ chối' : 'Rejected'),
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

  Widget _buildPaymentCard(PaymentModel payment) {
    final info = _statusInfo(payment.status);
    final methodLabel = payment.isBankTransfer
        ? (_isVi ? 'Chuyển khoản' : 'Bank transfer')
        : (_isVi ? 'Tiền mặt' : 'Cash');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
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
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      payment.invoiceCode,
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
                      color: info.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      info.label,
                      style: TextStyle(
                        color: info.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${payment.propertyName} • ${payment.roomName}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$methodLabel • ${TenantFormatters.formatDate(payment.createdAt)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    TenantFormatters.formatCurrency(payment.amount),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(bool noPaymentsAtAll) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(
            Icons.payments_outlined,
            size: 56,
            color: AppColors.textSecondary.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),
          Text(
            noPaymentsAtAll
                ? (_isVi
                      ? 'Bạn chưa có giao dịch thanh toán nào.'
                      : 'You do not have any payment transactions yet.')
                : (_isVi
                      ? 'Không tìm thấy giao dịch phù hợp.'
                      : 'No matching payments found.'),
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
