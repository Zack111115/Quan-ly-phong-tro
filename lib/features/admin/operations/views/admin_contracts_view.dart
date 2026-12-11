import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/admin/operations/models/admin_system_statistics.dart';
import 'package:roomease/features/admin/operations/repositories/admin_operations_repository.dart';
import 'package:roomease/features/admin/shared/admin_formatters.dart';
import 'package:roomease/features/owner/contracts/models/contract_model.dart';

/// Màn hình giám sát Hợp đồng & Yêu cầu xem phòng toàn hệ thống cho Admin.
class AdminContractsView extends StatefulWidget {
  final String currentLanguage;
  final AdminOperationsRepository? repository;

  const AdminContractsView({
    super.key,
    required this.currentLanguage,
    this.repository,
  });

  @override
  State<AdminContractsView> createState() => _AdminContractsViewState();
}

class _AdminContractsViewState extends State<AdminContractsView> {
  late final AdminOperationsRepository _repository;
  late Stream<List<ContractModel>> _contractsStream;
  late Stream<List<AdminViewingRequest>> _requestsStream;

  final TextEditingController _searchController = TextEditingController();
  int _tabIndex = 0; // 0 = Hợp đồng, 1 = Yêu cầu xem phòng
  String _searchQuery = '';
  String _contractStatusFilter = 'all';
  String _requestStatusFilter = 'all';

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? AdminOperationsRepository();
    _contractsStream = _repository.watchContracts();
    _requestsStream = _repository.watchViewingRequests();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _contractsStream = _repository.watchContracts();
      _requestsStream = _repository.watchViewingRequests();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Hợp đồng & Yêu cầu xem phòng' : 'Contracts & Viewing Requests',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment<int>(
                      value: 0,
                      icon: const Icon(Icons.description_outlined, size: 18),
                      label: Text(_isVi ? 'Hợp đồng' : 'Contracts'),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      icon: const Icon(Icons.mark_email_read_outlined, size: 18),
                      label: Text(_isVi ? 'Yêu cầu xem phòng' : 'Requests'),
                    ),
                  ],
                  selected: {_tabIndex},
                  onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: _isVi
                        ? 'Tìm theo mã, nhà trọ, phòng, người thuê...'
                        : 'Search by code, property, room, tenant...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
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
                    children: _tabIndex == 0
                        ? [
                            _contractChip('all', _isVi ? 'Tất cả' : 'All'),
                            _contractChip('active', _isVi ? 'Hiệu lực' : 'Active'),
                            _contractChip(
                              'expiring',
                              _isVi ? 'Sắp hết hạn' : 'Expiring',
                            ),
                            _contractChip('expired', _isVi ? 'Hết hạn' : 'Expired'),
                            _contractChip(
                              'terminated',
                              _isVi ? 'Đã thanh lý' : 'Terminated',
                            ),
                          ]
                        : [
                            _requestChip('all', _isVi ? 'Tất cả' : 'All'),
                            _requestChip('pending', _isVi ? 'Chờ duyệt' : 'Pending'),
                            _requestChip('approved', _isVi ? 'Đã duyệt' : 'Approved'),
                            _requestChip('rejected', _isVi ? 'Từ chối' : 'Rejected'),
                          ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _tabIndex == 0 ? _buildContractsList() : _buildRequestsList(),
          ),
        ],
      ),
    );
  }

  Widget _contractChip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _contractStatusFilter == value,
        onSelected: (_) => setState(() => _contractStatusFilter = value),
      ),
    );
  }

  Widget _requestChip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _requestStatusFilter == value,
        onSelected: (_) => setState(() => _requestStatusFilter = value),
      ),
    );
  }

  Widget _buildContractsList() {
    return StreamBuilder<List<ContractModel>>(
      stream: _contractsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppErrorMessage.format(snapshot.error!, isVietnamese: _isVi),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final contracts = (snapshot.data ?? []).where((c) {
          final status = c.displayStatus;
          final matchesStatus =
              _contractStatusFilter == 'all' ||
              status.name == _contractStatusFilter;
          final matchesQuery =
              _searchQuery.isEmpty ||
              c.contractCode.toLowerCase().contains(_searchQuery) ||
              c.propertyName.toLowerCase().contains(_searchQuery) ||
              c.roomName.toLowerCase().contains(_searchQuery) ||
              c.tenantNames.any((n) => n.toLowerCase().contains(_searchQuery));
          return matchesStatus && matchesQuery;
        }).toList();

        if (contracts.isEmpty) {
          return Center(
            child: Text(
              _isVi ? 'Không có hợp đồng phù hợp.' : 'No matching contracts.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: contracts.length,
          itemBuilder: (context, index) => _buildContractCard(contracts[index]),
        );
      },
    );
  }

  Widget _buildContractCard(ContractModel contract) {
    final status = contract.displayStatus;
    final statusColor = switch (status) {
      ContractStatus.active => AppColors.available,
      ContractStatus.expiring => Colors.orange,
      ContractStatus.expired => AppColors.overdue,
      ContractStatus.terminated => AppColors.textSecondary,
    };

    final statusLabel = switch (status) {
      ContractStatus.active => _isVi ? 'Đang hiệu lực' : 'Active',
      ContractStatus.expiring => _isVi ? 'Sắp hết hạn' : 'Expiring',
      ContractStatus.expired => _isVi ? 'Hết hạn' : 'Expired',
      ContractStatus.terminated => _isVi ? 'Đã thanh lý' : 'Terminated',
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
          child: Icon(Icons.description_outlined, color: statusColor),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                contract.contractCode,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Text(
              AdminFormatters.formatCurrency(contract.monthlyRent),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                fontSize: 13,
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
                '${contract.propertyName} • ${contract.roomName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 3),
              Text(
                '${AdminFormatters.formatDate(contract.startDate)} → ${AdminFormatters.formatDate(contract.endDate)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        onTap: () => _showContractDetail(contract, statusLabel, statusColor),
      ),
    );
  }

  void _showContractDetail(
    ContractModel contract,
    String statusLabel,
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
                      contract.contractCode,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(
                      statusLabel,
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
              _detailRow(_isVi ? 'Nhà trọ' : 'Property', contract.propertyName),
              _detailRow(_isVi ? 'Phòng' : 'Room', contract.roomName),
              _detailRow(
                _isVi ? 'Người thuê' : 'Tenants',
                contract.tenantNames.join(', '),
              ),
              _detailRow(
                _isVi ? 'Giá thuê/tháng' : 'Monthly rent',
                AdminFormatters.formatCurrency(contract.monthlyRent),
              ),
              _detailRow(
                _isVi ? 'Tiền cọc' : 'Deposit',
                AdminFormatters.formatCurrency(contract.deposit),
              ),
              _detailRow(
                _isVi ? 'Ngày thu hàng tháng' : 'Payment day',
                '${contract.paymentDay}',
              ),
              _detailRow(
                _isVi ? 'Thời hạn' : 'Period',
                '${AdminFormatters.formatDate(contract.startDate)} - ${AdminFormatters.formatDate(contract.endDate)}',
              ),
              if (contract.note.isNotEmpty)
                _detailRow(_isVi ? 'Ghi chú' : 'Note', contract.note),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequestsList() {
    return StreamBuilder<List<AdminViewingRequest>>(
      stream: _requestsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppErrorMessage.format(snapshot.error!, isVietnamese: _isVi),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final list = (snapshot.data ?? []).where((r) {
          final matchesStatus =
              _requestStatusFilter == 'all' || r.status == _requestStatusFilter;
          final matchesQuery =
              _searchQuery.isEmpty ||
              r.tenantName.toLowerCase().contains(_searchQuery) ||
              r.propertyName.toLowerCase().contains(_searchQuery) ||
              r.roomCode.toLowerCase().contains(_searchQuery) ||
              r.roomName.toLowerCase().contains(_searchQuery);
          return matchesStatus && matchesQuery;
        }).toList();

        if (list.isEmpty) {
          return Center(
            child: Text(
              _isVi
                  ? 'Không có yêu cầu xem phòng nào.'
                  : 'No viewing requests found.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (context, index) => _buildRequestCard(list[index]),
        );
      },
    );
  }

  Widget _buildRequestCard(AdminViewingRequest req) {
    final statusColor = switch (req.status) {
      'approved' => AppColors.available,
      'rejected' => AppColors.overdue,
      _ => Colors.orange,
    };

    final statusLabel = switch (req.status) {
      'approved' => _isVi ? 'Đã duyệt' : 'Approved',
      'rejected' => _isVi ? 'Từ chối' : 'Rejected',
      _ => _isVi ? 'Chờ duyệt' : 'Pending',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 0,
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${req.roomCode} - ${req.roomName}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _isVi ? 'Xóa yêu cầu' : 'Delete request',
                  onPressed: () => _confirmDeleteRequest(req),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.overdue,
                    size: 20,
                  ),
                ),
              ],
            ),
            Text(
              '${req.propertyName} • ${AdminFormatters.formatCurrency(req.rentPrice)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${req.tenantName} (${req.tenantPhone.isEmpty ? req.tenantEmail : req.tenantPhone})',
              style: const TextStyle(fontSize: 13),
            ),
            if (req.tenantMessage.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '"${req.tenantMessage}"',
                style: const TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              AdminFormatters.formatDateTime(req.createdAt),
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteRequest(AdminViewingRequest req) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_isVi ? 'Xóa yêu cầu xem phòng?' : 'Delete viewing request?'),
        content: Text(
          _isVi
              ? 'Xóa yêu cầu xem phòng ${req.roomCode} từ ${req.tenantName}?'
              : 'Remove viewing request for ${req.roomCode} from ${req.tenantName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_isVi ? 'Hủy' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.overdue),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_isVi ? 'Xóa' : 'Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await _repository.deleteViewingRequest(req.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVi ? 'Đã xóa yêu cầu xem phòng.' : 'Viewing request deleted.',
          ),
          backgroundColor: AppColors.available,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AdminFormatters.cleanError(error)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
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
}
