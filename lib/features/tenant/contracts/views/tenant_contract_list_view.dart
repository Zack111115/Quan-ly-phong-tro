import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/tenant/contracts/viewmodels/tenant_contract_view_model.dart';
import 'package:roomease/features/tenant/contracts/views/tenant_contract_detail_view.dart';
import 'package:roomease/features/tenant/shared/tenant_formatters.dart';

class TenantContractListView extends StatefulWidget {
  final String currentLanguage;

  const TenantContractListView({super.key, this.currentLanguage = 'vi'});

  @override
  State<TenantContractListView> createState() => _TenantContractListViewState();
}

class _TenantContractListViewState extends State<TenantContractListView> {
  late final TenantContractViewModel _viewModel;
  late final Stream<List<ContractModel>> _contractsStream;
  final TextEditingController _searchController = TextEditingController();

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = TenantContractViewModel();
    _contractsStream = _viewModel.watchMyContracts();
  }

  @override
  void dispose() {
    _searchController.dispose();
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
          _isVi ? 'Phòng & Hợp đồng' : 'Room & Contracts',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface,
      ),
      body: StreamBuilder<List<ContractModel>>(
        stream: _contractsStream,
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

          final allContracts = snapshot.data ?? const [];

          return AnimatedBuilder(
            animation: _viewModel,
            builder: (context, _) {
              final filtered = _viewModel.filterContracts(allContracts);
              final activeCount = allContracts
                  .where(
                    (c) =>
                        c.displayStatus == ContractStatus.active ||
                        c.displayStatus == ContractStatus.expiring,
                  )
                  .length;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSummaryCard(allContracts.length, activeCount),
                  const SizedBox(height: 16),
                  _buildSearchBar(),
                  const SizedBox(height: 12),
                  _buildFilters(),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    _buildEmpty(allContracts.isEmpty)
                  else
                    ...filtered.map(_buildContractCard),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(int total, int active) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.description_outlined,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isVi ? 'Hợp đồng của bạn' : 'Your contracts',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isVi
                      ? '$active đang hiệu lực / $total tổng'
                      : '$active active / $total total',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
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
            ? 'Tìm theo mã hợp đồng, phòng, nhà trọ...'
            : 'Search code, room, property...',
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
      ('active', _isVi ? 'Đang hiệu lực' : 'Active'),
      ('expiring', _isVi ? 'Sắp hết hạn' : 'Expiring'),
      ('expired', _isVi ? 'Đã hết hạn' : 'Expired'),
      ('terminated', _isVi ? 'Đã chấm dứt' : 'Terminated'),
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

  Widget _buildContractCard(ContractModel contract) {
    final status = contract.displayStatus;
    final info = _statusInfo(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TenantContractDetailView(
                contract: contract,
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
                      contract.contractCode,
                      style: const TextStyle(
                        fontSize: 16,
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
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.apartment_outlined,
                    size: 17,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${contract.propertyName} • ${contract.roomName}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.date_range_outlined,
                    size: 17,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${TenantFormatters.formatDate(contract.startDate)} - ${TenantFormatters.formatDate(contract.endDate)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isVi ? 'Giá thuê / tháng' : 'Monthly rent',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    TenantFormatters.formatCurrency(contract.monthlyRent),
                    style: const TextStyle(
                      fontSize: 15,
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

  Widget _buildEmpty(bool noContractsAtAll) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(
            Icons.description_outlined,
            size: 56,
            color: AppColors.textSecondary.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),
          Text(
            noContractsAtAll
                ? (_isVi
                      ? 'Bạn chưa có hợp đồng thuê phòng nào.'
                      : 'You do not have any rental contracts yet.')
                : (_isVi
                      ? 'Không tìm thấy hợp đồng phù hợp.'
                      : 'No matching contracts found.'),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text(
              _isVi
                  ? 'Không thể tải danh sách hợp đồng.'
                  : 'Unable to load contracts.',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              AppErrorMessage.format(error, isVietnamese: _isVi),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
