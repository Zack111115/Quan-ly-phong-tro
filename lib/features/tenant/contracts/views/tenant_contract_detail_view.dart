import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/tenant/contracts/models/tenant_contract_detail_model.dart';
import 'package:roomease/features/tenant/contracts/viewmodels/tenant_contract_view_model.dart';
import 'package:roomease/features/tenant/shared/tenant_formatters.dart';

class TenantContractDetailView extends StatefulWidget {
  final ContractModel contract;
  final String currentLanguage;

  const TenantContractDetailView({
    super.key,
    required this.contract,
    this.currentLanguage = 'vi',
  });

  @override
  State<TenantContractDetailView> createState() =>
      _TenantContractDetailViewState();
}

class _TenantContractDetailViewState extends State<TenantContractDetailView> {
  late final TenantContractViewModel _viewModel;
  late Future<TenantContractDetailModel> _detailFuture;

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = TenantContractViewModel();
    _detailFuture = _viewModel.loadContractDetail(widget.contract);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  ({String label, Color color}) _statusInfo(ContractStatus status) {
    switch (status) {
      case ContractStatus.active:
        return (
          label: _isVi ? 'Đang hiệu lực' : 'Active',
          color: AppColors.available,
        );
      case ContractStatus.expiring:
        return (
          label: _isVi ? 'Sắp hết hạn' : 'Expiring soon',
          color: AppColors.pending,
        );
      case ContractStatus.expired:
        return (
          label: _isVi ? 'Đã hết hạn' : 'Expired',
          color: AppColors.overdue,
        );
      case ContractStatus.terminated:
        return (
          label: _isVi ? 'Đã chấm dứt' : 'Terminated',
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
          _isVi ? 'Chi tiết hợp đồng' : 'Contract details',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface,
      ),
      body: FutureBuilder<TenantContractDetailModel>(
        future: _detailFuture,
        initialData: TenantContractDetailModel(contract: widget.contract),
        builder: (context, snapshot) {
          final detail =
              snapshot.data ??
              TenantContractDetailModel(contract: widget.contract);
          return _buildBody(
            detail,
            isLoadingExtras:
                snapshot.connectionState == ConnectionState.waiting,
          );
        },
      ),
    );
  }

  Widget _buildBody(
    TenantContractDetailModel detail, {
    required bool isLoadingExtras,
  }) {
    final contract = detail.contract;
    final room = detail.room;
    final property = detail.property;
    final status = contract.displayStatus;
    final statusInfo = _statusInfo(status);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endDay = DateTime(
      contract.endDate.year,
      contract.endDate.month,
      contract.endDate.day,
    );
    final daysRemaining = endDay.difference(today).inDays;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildHeader(contract, statusInfo.label, statusInfo.color),
        if (status == ContractStatus.expiring && daysRemaining >= 0) ...[
          const SizedBox(height: 12),
          _buildNoticeBanner(
            color: AppColors.pending,
            icon: Icons.warning_amber_rounded,
            message: _isVi
                ? 'Hợp đồng còn $daysRemaining ngày nữa hết hạn. Hãy liên hệ chủ trọ nếu cần gia hạn.'
                : 'Contract expires in $daysRemaining days. Contact your landlord to renew.',
          ),
        ] else if (status == ContractStatus.expired) ...[
          const SizedBox(height: 12),
          _buildNoticeBanner(
            color: AppColors.overdue,
            icon: Icons.event_busy_outlined,
            message: _isVi
                ? 'Hợp đồng đã quá ngày kết thúc.'
                : 'This contract has passed its end date.',
          ),
        ],
        if (isLoadingExtras) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        const SizedBox(height: 16),
        _buildSection(
          title: _isVi ? 'Thông tin hợp đồng' : 'Contract information',
          icon: Icons.description_outlined,
          children: [
            _buildInfoRow(
              _isVi ? 'Mã hợp đồng' : 'Contract code',
              contract.contractCode,
            ),
            _buildInfoRow(
              _isVi ? 'Ngày bắt đầu' : 'Start date',
              TenantFormatters.formatDate(contract.startDate),
            ),
            _buildInfoRow(
              _isVi ? 'Ngày kết thúc' : 'End date',
              TenantFormatters.formatDate(contract.endDate),
            ),
            _buildInfoRow(
              _isVi ? 'Ngày thanh toán' : 'Payment day',
              _isVi
                  ? 'Ngày ${contract.paymentDay} hằng tháng'
                  : 'Day ${contract.paymentDay} monthly',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildSection(
          title: _isVi ? 'Thông tin phòng & nhà trọ' : 'Room & Property',
          icon: Icons.meeting_room_outlined,
          children: [
            _buildInfoRow(
              _isVi ? 'Nhà trọ' : 'Property',
              property?.name.isNotEmpty == true
                  ? property!.name
                  : contract.propertyName,
            ),
            if (property != null && property.address.isNotEmpty)
              _buildInfoRow(_isVi ? 'Địa chỉ' : 'Address', property.address),
            _buildInfoRow(
              _isVi ? 'Phòng' : 'Room',
              room != null && room.roomCode.isNotEmpty
                  ? '${room.roomCode} - ${room.name}'
                  : contract.roomName,
            ),
            if (room != null) ...[
              _buildInfoRow(
                _isVi ? 'Tầng' : 'Floor',
                _isVi ? 'Tầng ${room.floor}' : 'Floor ${room.floor}',
              ),
              _buildInfoRow(
                _isVi ? 'Diện tích' : 'Area',
                '${TenantFormatters.formatNumber(room.area)} m²',
              ),
              if (room.description.trim().isNotEmpty)
                _buildInfoRow(
                  _isVi ? 'Mô tả phòng' : 'Room description',
                  room.description,
                ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        _buildSection(
          title: _isVi ? 'Thông tin tài chính' : 'Financial details',
          icon: Icons.payments_outlined,
          children: [
            _buildInfoRow(
              _isVi ? 'Giá thuê mỗi tháng' : 'Monthly rent',
              TenantFormatters.formatCurrency(contract.monthlyRent),
            ),
            _buildInfoRow(
              _isVi ? 'Tiền đặt cọc' : 'Deposit',
              TenantFormatters.formatCurrency(contract.deposit),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildSection(
          title: _isVi ? 'Thành viên thuê phòng' : 'Tenants on contract',
          icon: Icons.people_outline,
          children: contract.tenantNames.isEmpty
              ? [
                  _buildInfoRow(
                    _isVi ? 'Người thuê' : 'Tenant',
                    _isVi ? 'Chưa có thông tin' : 'Unavailable',
                  ),
                ]
              : contract.tenantNames
                    .asMap()
                    .entries
                    .map(
                      (entry) => _buildInfoRow(
                        _isVi
                            ? 'Người thuê ${entry.key + 1}'
                            : 'Tenant ${entry.key + 1}',
                        entry.value,
                      ),
                    )
                    .toList(),
        ),
        const SizedBox(height: 16),
        _buildSection(
          title: _isVi ? 'Thông tin chủ trọ' : 'Landlord contact',
          icon: Icons.person_outline,
          children: [
            _buildInfoRow(
              _isVi ? 'Họ tên' : 'Full name',
              detail.ownerName.isEmpty
                  ? (_isVi ? 'Chưa có thông tin' : 'Unavailable')
                  : detail.ownerName,
            ),
            if (detail.ownerPhone.isNotEmpty)
              _buildInfoRow(
                _isVi ? 'Số điện thoại' : 'Phone',
                detail.ownerPhone,
              ),
            if (detail.ownerEmail.isNotEmpty)
              _buildInfoRow('Email', detail.ownerEmail),
          ],
        ),
        if (contract.note.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildSection(
            title: _isVi ? 'Ghi chú' : 'Notes',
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
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildHeader(
    ContractModel contract,
    String statusLabel,
    Color statusColor,
  ) {
    return Container(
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
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(color: statusColor, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoticeBanner({
    required Color color,
    required IconData icon,
    required String message,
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
              message,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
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
