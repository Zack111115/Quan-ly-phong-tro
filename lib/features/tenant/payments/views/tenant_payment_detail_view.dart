import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/tenant/payments/viewmodels/tenant_payment_view_model.dart';
import 'package:roomease/features/tenant/shared/tenant_formatters.dart';

class TenantPaymentDetailView extends StatefulWidget {
  final String paymentId;
  final PaymentModel? initialPayment;
  final String currentLanguage;

  const TenantPaymentDetailView({
    super.key,
    required this.paymentId,
    this.initialPayment,
    this.currentLanguage = 'vi',
  });

  @override
  State<TenantPaymentDetailView> createState() =>
      _TenantPaymentDetailViewState();
}

class _TenantPaymentDetailViewState extends State<TenantPaymentDetailView> {
  late final TenantPaymentViewModel _viewModel;
  late final Stream<PaymentModel?> _paymentStream;

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = TenantPaymentViewModel();
    _paymentStream = _viewModel.watchPaymentById(widget.paymentId);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  ({String label, Color color, IconData icon}) _statusInfo(
    PaymentStatus status,
  ) {
    switch (status) {
      case PaymentStatus.confirmed:
        return (
          label: _isVi ? 'Đã xác nhận' : 'Confirmed',
          color: AppColors.available,
          icon: Icons.check_circle_outline,
        );
      case PaymentStatus.rejected:
        return (
          label: _isVi ? 'Bị từ chối' : 'Rejected',
          color: AppColors.overdue,
          icon: Icons.cancel_outlined,
        );
      case PaymentStatus.pending:
        return (
          label: _isVi ? 'Chờ xác nhận' : 'Pending confirmation',
          color: AppColors.pending,
          icon: Icons.hourglass_top_outlined,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Chi tiết thanh toán' : 'Payment details',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface,
      ),
      body: StreamBuilder<PaymentModel?>(
        stream: _paymentStream,
        initialData: widget.initialPayment,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AppErrorMessage.format(
                    snapshot.error!,
                    isVietnamese: _isVi,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              snapshot.data == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final payment = snapshot.data;
          if (payment == null) {
            return Center(
              child: Text(
                _isVi ? 'Không tìm thấy giao dịch.' : 'Payment not found.',
              ),
            );
          }

          return _buildContent(payment);
        },
      ),
    );
  }

  Widget _buildContent(PaymentModel payment) {
    final statusInfo = _statusInfo(payment.status);
    final methodLabel = payment.isBankTransfer
        ? (_isVi ? 'Chuyển khoản' : 'Bank transfer')
        : (_isVi ? 'Tiền mặt' : 'Cash');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: statusInfo.color.withValues(alpha: 0.12),
                child: Icon(statusInfo.icon, color: statusInfo.color, size: 30),
              ),
              const SizedBox(height: 12),
              Text(
                TenantFormatters.formatCurrency(payment.amount),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusInfo.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusInfo.label,
                  style: TextStyle(
                    color: statusInfo.color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (payment.isPending)
          _buildNoticeBanner(
            color: AppColors.pending,
            icon: Icons.info_outline,
            text: _isVi
                ? 'Phiếu thanh toán đang chờ chủ trọ đối chiếu và xác nhận.'
                : 'This payment is awaiting confirmation from your landlord.',
          ),
        if (payment.isRejected)
          _buildNoticeBanner(
            color: AppColors.overdue,
            icon: Icons.error_outline,
            text: _isVi
                ? 'Phiếu thanh toán đã bị từ chối. Xem ghi chú bên dưới và liên hệ chủ trọ nếu cần.'
                : 'This payment was rejected. Check the note below for details.',
          ),
        if (payment.isPending || payment.isRejected) const SizedBox(height: 16),
        _buildSection(
          title: _isVi ? 'Thông tin giao dịch' : 'Transaction info',
          icon: Icons.receipt_long_outlined,
          children: [
            _buildInfoRow(
              _isVi ? 'Mã hóa đơn' : 'Invoice code',
              payment.invoiceCode,
            ),
            _buildInfoRow(_isVi ? 'Nhà trọ' : 'Property', payment.propertyName),
            _buildInfoRow(_isVi ? 'Phòng' : 'Room', payment.roomName),
            _buildInfoRow(_isVi ? 'Phương thức' : 'Method', methodLabel),
            if (payment.transactionCode.trim().isNotEmpty)
              _buildInfoRow(
                _isVi ? 'Mã giao dịch' : 'Reference code',
                payment.transactionCode,
              ),
            _buildInfoRow(
              _isVi ? 'Ngày tạo' : 'Created at',
              TenantFormatters.formatDateTime(
                payment.createdAt,
                emptyText: _isVi ? 'Chưa có thông tin' : 'Unavailable',
              ),
            ),
            if (payment.confirmedAt != null)
              _buildInfoRow(
                _isVi ? 'Ngày xác nhận' : 'Confirmed at',
                TenantFormatters.formatDateTime(payment.confirmedAt),
              ),
          ],
        ),
        if (payment.note.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildSection(
            title: _isVi ? 'Ghi chú' : 'Notes',
            icon: Icons.notes_outlined,
            children: [
              Text(
                payment.note,
                style: TextStyle(
                  color: payment.isRejected
                      ? AppColors.overdue
                      : AppColors.textPrimary,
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

  Widget _buildNoticeBanner({
    required Color color,
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
