import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/contracts/models/contract_model.dart';

class ContractDetailView extends StatelessWidget {
  final ContractModel contract;
  final Future<void> Function() onTerminate;

  const ContractDetailView({
    super.key,
    required this.contract,
    required this.onTerminate,
  });

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  String _formatMoney(int amount) {
    return NumberFormat('#,###', 'vi_VN').format(amount);
  }

  String _statusText(ContractStatus status) {
    switch (status) {
      case ContractStatus.active:
        return 'Đang hiệu lực';
      case ContractStatus.expiring:
        return 'Sắp hết hạn';
      case ContractStatus.expired:
        return 'Đã hết hạn';
      case ContractStatus.terminated:
        return 'Đã chấm dứt';
    }
  }

  Color _statusColor(ContractStatus status) {
    switch (status) {
      case ContractStatus.active:
        return AppColors.available;
      case ContractStatus.expiring:
        return AppColors.pending;
      case ContractStatus.expired:
        return AppColors.overdue;
      case ContractStatus.terminated:
        return AppColors.inactive;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = contract.displayStatus;
    final statusColor = _statusColor(status);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Chi tiết hợp đồng'),
        backgroundColor: AppColors.surface,
        actions: [
          if (contract.status != ContractStatus.terminated)
            IconButton(
              tooltip: 'Chấm dứt hợp đồng',
              icon: const Icon(Icons.block_outlined),
              onPressed: () => _confirmTerminate(context),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(statusColor, status),
            const SizedBox(height: 20),
            _buildSection(
              title: 'Thông tin hợp đồng',
              icon: Icons.description_outlined,
              children: [
                _buildInfoRow('Mã hợp đồng', contract.contractCode),
                _buildInfoRow('Ngày bắt đầu', _formatDate(contract.startDate)),
                _buildInfoRow('Ngày kết thúc', _formatDate(contract.endDate)),
                _buildInfoRow(
                  'Ngày thanh toán',
                  'Ngày ${contract.paymentDay} hằng tháng',
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              title: 'Thông tin phòng',
              icon: Icons.meeting_room_outlined,
              children: [
                _buildInfoRow('Nhà trọ', contract.propertyName),
                _buildInfoRow('Phòng', contract.roomName),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              title: 'Thông tin người thuê',
              icon: Icons.people_outline,
              children: [
                if (contract.tenantNames.isEmpty)
                  _buildInfoRow('Người thuê', 'Chưa có thông tin')
                else
                  ...contract.tenantNames.map(
                    (name) => _buildInfoRow('Người thuê', name),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              title: 'Thông tin tài chính',
              icon: Icons.payments_outlined,
              children: [
                _buildInfoRow(
                  'Giá thuê mỗi tháng',
                  '${_formatMoney(contract.monthlyRent)} đ',
                ),
                _buildInfoRow(
                  'Tiền đặt cọc',
                  '${_formatMoney(contract.deposit)} đ',
                ),
              ],
            ),
            if (contract.note.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSection(
                title: 'Ghi chú',
                icon: Icons.notes_outlined,
                children: [
                  Text(
                    contract.note,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ],
            if (contract.status != ContractStatus.terminated) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmTerminate(context),
                  icon: const Icon(Icons.block_outlined),
                  label: const Text('Chấm dứt hợp đồng'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.overdue,
                    side: const BorderSide(color: AppColors.overdue),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color statusColor, ContractStatus status) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            contract.contractCode,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              _statusText(status),
              style: TextStyle(color: statusColor, fontWeight: FontWeight.w600),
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
      width: double.infinity,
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
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmTerminate(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Chấm dứt hợp đồng?'),
          content: Text(
            'Bạn có chắc chắn muốn chấm dứt hợp đồng '
            '${contract.contractCode} không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.overdue),
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await onTerminate();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã chấm dứt hợp đồng thành công.')),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppErrorMessage.format(error)),
        ),
      );
    }
  }
}
