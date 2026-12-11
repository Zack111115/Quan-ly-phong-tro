import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/features/admin/accounts/models/admin_user_model.dart';
import 'package:roomease/features/admin/accounts/repositories/admin_user_repository.dart';
import 'package:roomease/features/admin/accounts/viewmodels/admin_accounts_view_model.dart';
import 'package:roomease/features/admin/shared/admin_formatters.dart';

/// Màn hình Quản lý tài khoản người dùng cho Admin.
class AdminAccountsView extends StatefulWidget {
  final String currentLanguage;
  final AdminAccountsViewModel? viewModel;

  const AdminAccountsView({
    super.key,
    required this.currentLanguage,
    this.viewModel,
  });

  @override
  State<AdminAccountsView> createState() => _AdminAccountsViewState();
}

class _AdminAccountsViewState extends State<AdminAccountsView> {
  late final AdminAccountsViewModel _viewModel;
  late final bool _ownsViewModel;
  final TextEditingController _searchController = TextEditingController();

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _ownsViewModel = false;
    } else {
      _viewModel = AdminAccountsViewModel();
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
        final users = _viewModel.filteredUsers;

        return Column(
          children: [
            _buildSummaryStrip(),
            _buildFilterControls(),
            const Divider(height: 1),
            Expanded(
              child: _buildBody(users),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryStrip() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          _SummaryPill(
            label: _isVi ? 'Tổng' : 'Total',
            count: _viewModel.totalCount,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          _SummaryPill(
            label: _isVi ? 'Hoạt động' : 'Active',
            count: _viewModel.activeCount,
            color: AppColors.available,
          ),
          const SizedBox(width: 8),
          _SummaryPill(
            label: _isVi ? 'Đã khóa' : 'Locked',
            count: _viewModel.inactiveCount,
            color: AppColors.overdue,
          ),
          const SizedBox(width: 8),
          _SummaryPill(
            label: _isVi ? 'Chờ duyệt' : 'Pending',
            count: _viewModel.pendingCount,
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: _viewModel.setSearchQuery,
            decoration: InputDecoration(
              hintText: _isVi
                  ? 'Tìm theo tên, email, SĐT hoặc UID...'
                  : 'Search by name, email, phone or UID...',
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
              children: [
                _roleChip('all', _isVi ? 'Tất cả vai trò' : 'All roles'),
                _roleChip(
                  'owner',
                  _isVi
                      ? 'Chủ trọ (${_viewModel.ownerCount})'
                      : 'Owners (${_viewModel.ownerCount})',
                ),
                _roleChip(
                  'tenant',
                  _isVi
                      ? 'Người thuê (${_viewModel.tenantCount})'
                      : 'Tenants (${_viewModel.tenantCount})',
                ),
                _roleChip(
                  'admin',
                  'Admin (${_viewModel.adminCount})',
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _statusChip('all', _isVi ? 'Mọi trạng thái' : 'Any status'),
                _statusChip('active', _isVi ? 'Hoạt động' : 'Active'),
                _statusChip('inactive', _isVi ? 'Đã khóa' : 'Locked'),
                _statusChip('pending', _isVi ? 'Chờ duyệt' : 'Pending'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleChip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _viewModel.roleFilter == value,
        onSelected: (_) => _viewModel.setRoleFilter(value),
      ),
    );
  }

  Widget _statusChip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _viewModel.statusFilter == value,
        onSelected: (_) => _viewModel.setStatusFilter(value),
      ),
    );
  }

  Widget _buildBody(List<AdminUserModel> users) {
    if (_viewModel.isLoading && _viewModel.allUsers.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_viewModel.errorMessage != null && _viewModel.allUsers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                _isVi
                    ? 'Không thể tải danh sách tài khoản.'
                    : 'Unable to load accounts.',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                _viewModel.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _viewModel.refresh,
                icon: const Icon(Icons.refresh),
                label: Text(_isVi ? 'Thử lại' : 'Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (users.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.manage_accounts_outlined,
              size: 56,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              _isVi ? 'Không có tài khoản phù hợp.' : 'No matching accounts.',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (_viewModel.searchQuery.isNotEmpty ||
                _viewModel.roleFilter != 'all' ||
                _viewModel.statusFilter != 'all') ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  _viewModel.clearFilters();
                },
                icon: const Icon(Icons.filter_list_off),
                label: Text(_isVi ? 'Xóa bộ lọc' : 'Clear filters'),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _viewModel.refresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: users.length,
        itemBuilder: (context, index) => _buildUserCard(users[index]),
      ),
    );
  }

  Widget _buildUserCard(AdminUserModel user) {
    final isSelf = user.uid == _viewModel.currentAdminUid;
    final isUpdating = _viewModel.updatingUid == user.uid;
    final statusColor = _statusColor(user.status);
    final roleColor = _roleColor(user.role);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 0,
      color: AppColors.surface,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openUserDetail(user),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: statusColor.withValues(alpha: 0.15),
                backgroundImage:
                    user.avatarUrl != null && user.avatarUrl!.isNotEmpty
                        ? NetworkImage(user.avatarUrl!)
                        : null,
                child: user.avatarUrl == null || user.avatarUrl!.isEmpty
                    ? Text(
                        user.fullName.isEmpty
                            ? '?'
                            : user.fullName.trim()[0].toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.fullName.isEmpty
                                ? (_isVi ? 'Chưa đặt tên' : 'Unnamed user')
                                : user.fullName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (isSelf) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _isVi ? 'Bạn' : 'You',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.email,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (user.phone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        user.phone,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _Badge(
                          text: user.localizedRoleName(_isVi),
                          color: roleColor,
                        ),
                        _Badge(
                          text: user.localizedStatusName(_isVi),
                          color: statusColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isUpdating)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (!isSelf)
                PopupMenuButton<String>(
                  onSelected: (status) => _confirmAndChangeStatus(user, status),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'active',
                      enabled: user.status != 'active',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            size: 18,
                            color: AppColors.available,
                          ),
                          const SizedBox(width: 8),
                          Text(_isVi ? 'Kích hoạt' : 'Activate'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'pending',
                      enabled: user.status != 'pending',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.hourglass_empty_outlined,
                            size: 18,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 8),
                          Text(_isVi ? 'Chuyển chờ duyệt' : 'Set pending'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'inactive',
                      enabled: user.status != 'inactive',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_outline,
                            size: 18,
                            color: AppColors.overdue,
                          ),
                          const SizedBox(width: 8),
                          Text(_isVi ? 'Khóa tài khoản' : 'Lock account'),
                        ],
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

  Future<void> _confirmAndChangeStatus(
    AdminUserModel user,
    String newStatus,
  ) async {
    if (newStatus == 'inactive') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              _isVi ? 'Xác nhận khóa tài khoản' : 'Confirm Lock Account',
            ),
            content: Text(
              _isVi
                  ? 'Bạn có chắc muốn khóa tài khoản "${user.fullName.isEmpty ? user.email : user.fullName}"?'
                  : 'Are you sure you want to lock "${user.fullName.isEmpty ? user.email : user.fullName}"?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(_isVi ? 'Hủy' : 'Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.overdue,
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(_isVi ? 'Khóa tài khoản' : 'Lock'),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !mounted) return;
    }

    final ok = await _viewModel.setUserStatus(uid: user.uid, status: newStatus);
    if (!mounted) return;

    if (ok) {
      final message = switch (newStatus) {
        'active' => _isVi ? 'Đã kích hoạt tài khoản.' : 'Account activated.',
        'pending' => _isVi ? 'Đã chuyển sang chờ duyệt.' : 'Set to pending.',
        _ => _isVi ? 'Đã khóa tài khoản.' : 'Account locked.',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.available),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _viewModel.errorMessage ??
                (_isVi ? 'Không thể cập nhật trạng thái.' : 'Update failed.'),
          ),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  void _openUserDetail(AdminUserModel user) {
    final isSelf = user.uid == _viewModel.currentAdminUid;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return FutureBuilder<AdminUserActivitySummary>(
          future: _viewModel.loadUserActivitySummary(user),
          builder: (context, snapshot) {
            final summary = snapshot.data;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: _statusColor(
                            user.status,
                          ).withValues(alpha: 0.15),
                          backgroundImage:
                              user.avatarUrl != null &&
                                      user.avatarUrl!.isNotEmpty
                                  ? NetworkImage(user.avatarUrl!)
                                  : null,
                          child:
                              user.avatarUrl == null || user.avatarUrl!.isEmpty
                                  ? Text(
                                      user.fullName.isEmpty
                                          ? '?'
                                          : user.fullName
                                                .trim()[0]
                                                .toUpperCase(),
                                      style: TextStyle(
                                        color: _statusColor(user.status),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 22,
                                      ),
                                    )
                                  : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName.isEmpty
                                    ? (_isVi ? 'Chưa đặt tên' : 'Unnamed user')
                                    : user.fullName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                children: [
                                  _Badge(
                                    text: user.localizedRoleName(_isVi),
                                    color: _roleColor(user.role),
                                  ),
                                  _Badge(
                                    text: user.localizedStatusName(_isVi),
                                    color: _statusColor(user.status),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _detailRow('Email', user.email),
                    _detailRow(
                      _isVi ? 'Số điện thoại' : 'Phone',
                      user.phone.isEmpty ? '--' : user.phone,
                    ),
                    Row(
                      children: [
                        Expanded(child: _detailRow('UID', user.uid)),
                        IconButton(
                          tooltip: _isVi ? 'Sao chép UID' : 'Copy UID',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: user.uid));
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  _isVi ? 'Đã sao chép UID.' : 'UID copied.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 18),
                        ),
                      ],
                    ),
                    _detailRow(
                      _isVi ? 'Ngày tạo' : 'Created',
                      AdminFormatters.formatDateTime(user.createdAt),
                    ),
                    _detailRow(
                      _isVi ? 'Cập nhật' : 'Updated',
                      AdminFormatters.formatDateTime(user.updatedAt),
                    ),
                    if (user.isOwner || user.isTenant) ...[
                      const Divider(height: 24),
                      Text(
                        _isVi ? 'Hoạt động liên kết' : 'Linked Activity',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const LinearProgressIndicator()
                      else if (summary != null)
                        Row(
                          children: [
                            Expanded(
                              child: _ActivityBox(
                                label: user.isOwner
                                    ? (_isVi ? 'Nhà trọ' : 'Properties')
                                    : (_isVi ? 'Hợp đồng' : 'Contracts'),
                                value: summary.primaryCount,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _ActivityBox(
                                label: user.isOwner
                                    ? (_isVi ? 'Phòng' : 'Rooms')
                                    : (_isVi ? 'Hóa đơn' : 'Invoices'),
                                value: summary.secondaryCount,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _ActivityBox(
                                label: user.isOwner
                                    ? (_isVi ? 'Hợp đồng' : 'Contracts')
                                    : (_isVi ? 'Thanh toán' : 'Payments'),
                                value: summary.tertiaryCount,
                              ),
                            ),
                          ],
                        ),
                    ],
                    if (!isSelf) ...[
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          if (user.status != 'active')
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () {
                                  Navigator.pop(sheetContext);
                                  _confirmAndChangeStatus(user, 'active');
                                },
                                icon: const Icon(Icons.check_circle_outline),
                                label: Text(_isVi ? 'Kích hoạt' : 'Activate'),
                              ),
                            ),
                          if (user.status != 'active' &&
                              user.status != 'inactive')
                            const SizedBox(width: 10),
                          if (user.status != 'inactive')
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.overdue,
                                  side: const BorderSide(
                                    color: AppColors.overdue,
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.pop(sheetContext);
                                  _confirmAndChangeStatus(user, 'inactive');
                                },
                                icon: const Icon(Icons.lock_outline),
                                label: Text(
                                  _isVi ? 'Khóa tài khoản' : 'Lock account',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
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
              value,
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

  Color _statusColor(String status) {
    switch (status) {
      case 'active':
        return AppColors.available;
      case 'inactive':
        return AppColors.overdue;
      case 'pending':
        return Colors.orange;
      default:
        return AppColors.textSecondary;
    }
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'owner':
        return Colors.deepPurple;
      case 'tenant':
        return Colors.teal;
      case 'admin':
        return AppColors.primary;
      default:
        return AppColors.textSecondary;
    }
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _SummaryPill({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;

  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _ActivityBox extends StatelessWidget {
  final String label;
  final int value;

  const _ActivityBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
