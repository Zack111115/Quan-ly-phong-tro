import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/features/admin/dashboard/models/admin_dashboard_model.dart';
import 'package:roomease/features/admin/dashboard/viewmodels/admin_dashboard_view_model.dart';
import 'package:roomease/features/admin/shared/admin_formatters.dart';

/// Tab Tổng quan hệ thống của phân hệ Admin.
class AdminOverviewTab extends StatelessWidget {
  final AdminDashboardViewModel viewModel;
  final String currentLanguage;
  final VoidCallback onOpenAccounts;
  final VoidCallback onOpenTransactions;
  final VoidCallback onOpenStatistics;
  final VoidCallback onOpenProperties;
  final VoidCallback onOpenContracts;

  const AdminOverviewTab({
    super.key,
    required this.viewModel,
    required this.currentLanguage,
    required this.onOpenAccounts,
    required this.onOpenTransactions,
    required this.onOpenStatistics,
    required this.onOpenProperties,
    required this.onOpenContracts,
  });

  bool get _isVi => currentLanguage == 'vi';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        if (viewModel.isLoading && viewModel.dashboard == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (viewModel.errorMessage != null && viewModel.dashboard == null) {
          return _buildError();
        }

        final data = viewModel.dashboard;
        if (data == null) {
          return Center(
            child: Text(
              _isVi
                  ? 'Chưa có dữ liệu tổng quan.'
                  : 'No overview data available.',
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: viewModel.refresh,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildWelcomeCard(data),
              if (viewModel.isLoading) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 20),
              _buildFinancialSnapshotCard(data),
              const SizedBox(height: 20),
              _buildSectionTitle(
                _isVi ? 'Tài khoản hệ thống' : 'System Accounts',
              ),
              const SizedBox(height: 12),
              _buildGrid([
                _OverviewStatItem(
                  title: _isVi ? 'Tổng tài khoản' : 'Total Users',
                  value: '${data.totalUsers}',
                  subtitle: _isVi
                      ? '${data.activeUsers} hoạt động'
                      : '${data.activeUsers} active',
                  icon: Icons.people_alt_outlined,
                  color: AppColors.primary,
                  onTap: onOpenAccounts,
                ),
                _OverviewStatItem(
                  title: _isVi ? 'Chủ trọ' : 'Owners',
                  value: '${data.totalOwners}',
                  subtitle: _isVi ? 'Chạm để quản lý' : 'Tap to manage',
                  icon: Icons.business_outlined,
                  color: Colors.deepPurple,
                  onTap: onOpenAccounts,
                ),
                _OverviewStatItem(
                  title: _isVi ? 'Người thuê' : 'Tenants',
                  value: '${data.totalTenants}',
                  subtitle: data.pendingUsers > 0
                      ? (_isVi
                            ? '${data.pendingUsers} chờ duyệt'
                            : '${data.pendingUsers} pending')
                      : (_isVi ? 'Đã đăng ký' : 'Registered'),
                  icon: Icons.person_outline,
                  color: Colors.teal,
                  onTap: onOpenAccounts,
                ),
                _OverviewStatItem(
                  title: _isVi ? 'Tài khoản khóa' : 'Locked Users',
                  value: '${data.inactiveUsers}',
                  subtitle: _isVi
                      ? '${data.totalAdmins} quản trị viên'
                      : '${data.totalAdmins} admins',
                  icon: Icons.lock_outline,
                  color: AppColors.overdue,
                  onTap: onOpenAccounts,
                ),
              ]),
              const SizedBox(height: 22),
              _buildSectionTitle(
                _isVi ? 'Vận hành nhà trọ' : 'Operations & Inventory',
              ),
              const SizedBox(height: 12),
              _buildGrid([
                _OverviewStatItem(
                  title: _isVi ? 'Nhà trọ' : 'Properties',
                  value: '${data.totalProperties}',
                  subtitle: _isVi ? 'Xem tất cả cơ sở' : 'View all properties',
                  icon: Icons.apartment_outlined,
                  color: Colors.indigo,
                  onTap: onOpenProperties,
                ),
                _OverviewStatItem(
                  title: _isVi ? 'Phòng trọ' : 'Rooms',
                  value: '${data.totalRooms}',
                  subtitle: _isVi
                      ? '${data.occupiedRooms} đã thuê • ${data.availableRooms} trống'
                      : '${data.occupiedRooms} occupied • ${data.availableRooms} free',
                  icon: Icons.meeting_room_outlined,
                  color: Colors.orange,
                  onTap: onOpenProperties,
                ),
                _OverviewStatItem(
                  title: _isVi ? 'Hợp đồng' : 'Contracts',
                  value: '${data.totalContracts}',
                  subtitle: _isVi
                      ? '${data.activeContracts} hiệu lực'
                      : '${data.activeContracts} active',
                  icon: Icons.description_outlined,
                  color: AppColors.available,
                  onTap: onOpenContracts,
                ),
                _OverviewStatItem(
                  title: _isVi ? 'Phòng bảo trì' : 'Maintenance',
                  value: '${data.maintenanceRooms}',
                  subtitle: _isVi
                      ? 'Lấp đầy ${data.occupancyRate.toStringAsFixed(0)}%'
                      : '${data.occupancyRate.toStringAsFixed(0)}% occupied',
                  icon: Icons.build_circle_outlined,
                  color: AppColors.occupied,
                  onTap: onOpenProperties,
                ),
              ]),
              const SizedBox(height: 22),
              _buildSectionTitle(
                _isVi ? 'Hóa đơn & Giao dịch' : 'Invoices & Payments',
              ),
              const SizedBox(height: 12),
              _buildGrid([
                _OverviewStatItem(
                  title: _isVi ? 'Tổng hóa đơn' : 'Total Invoices',
                  value: '${data.totalInvoices}',
                  subtitle: _isVi ? 'Toàn hệ thống' : 'Platform-wide',
                  icon: Icons.receipt_long_outlined,
                  color: Colors.blue,
                  onTap: onOpenTransactions,
                ),
                _OverviewStatItem(
                  title: _isVi ? 'Hóa đơn chưa thu' : 'Unpaid Invoices',
                  value: '${data.unpaidInvoices}',
                  subtitle: AdminFormatters.formatShortCurrency(
                    data.totalOutstandingInvoiceAmount,
                    isVi: _isVi,
                  ),
                  icon: Icons.receipt_outlined,
                  color: AppColors.overdue,
                  onTap: onOpenTransactions,
                ),
                _OverviewStatItem(
                  title: _isVi ? 'Tổng giao dịch' : 'Total Payments',
                  value: '${data.totalPayments}',
                  subtitle: _isVi ? 'Bấm để kiểm tra' : 'Tap to inspect',
                  icon: Icons.account_balance_wallet_outlined,
                  color: AppColors.available,
                  onTap: onOpenTransactions,
                ),
                _OverviewStatItem(
                  title: _isVi ? 'Chờ xác nhận' : 'Pending Payments',
                  value: '${data.pendingPayments}',
                  subtitle: AdminFormatters.formatShortCurrency(
                    data.totalPendingPaymentAmount,
                    isVi: _isVi,
                  ),
                  icon: Icons.pending_actions_outlined,
                  color: Colors.orange,
                  onTap: onOpenTransactions,
                ),
              ]),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWelcomeCard(AdminDashboardModel data) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_outlined,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isVi ? 'Trung tâm quản trị' : 'Admin Control Center',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isVi
                          ? 'Giám sát tài khoản, nhà trọ và dòng tiền toàn hệ thống.'
                          : 'Monitor accounts, properties, and cashflow platform-wide.',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isVi ? 'Tỷ lệ lấp đầy phòng' : 'Room Occupancy Rate',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (data.occupancyRate / 100).clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  '${data.occupancyRate.toStringAsFixed(1)}%',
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

  Widget _buildFinancialSnapshotCard(AdminDashboardModel data) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 0,
      color: AppColors.surface,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpenStatistics,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.insights_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isVi ? 'Tổng quan dòng tiền' : 'Financial Snapshot',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    _isVi ? 'Chi tiết' : 'Details',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _buildMoneyMetric(
                      label: _isVi ? 'Đã xác nhận' : 'Confirmed',
                      amount: data.totalConfirmedRevenue,
                      color: AppColors.available,
                    ),
                  ),
                  Expanded(
                    child: _buildMoneyMetric(
                      label: _isVi ? 'Chờ duyệt' : 'Pending',
                      amount: data.totalPendingPaymentAmount,
                      color: Colors.orange,
                    ),
                  ),
                  Expanded(
                    child: _buildMoneyMetric(
                      label: _isVi ? 'Còn công nợ' : 'Unpaid Debt',
                      amount: data.totalOutstandingInvoiceAmount,
                      color: AppColors.overdue,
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

  Widget _buildMoneyMetric({
    required String label,
    required int amount,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          AdminFormatters.formatShortCurrency(amount, isVi: _isVi),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 54, color: Colors.red),
            const SizedBox(height: 12),
            Text(
              _isVi
                  ? 'Không thể tải dữ liệu tổng quan'
                  : 'Unable to load dashboard data',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              viewModel.errorMessage ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: viewModel.refresh,
              icon: const Icon(Icons.refresh),
              label: Text(_isVi ? 'Thử lại' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildGrid(List<_OverviewStatItem> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 680 ? 4 : 2;
        final aspectRatio = constraints.maxWidth >= 680 ? 1.35 : 1.3;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: aspectRatio,
          ),
          itemBuilder: (context, index) => _buildStatCard(items[index]),
        );
      },
    );
  }

  Widget _buildStatCard(_OverviewStatItem item) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: item.onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(item.icon, color: item.color, size: 19),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.value,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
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
}

class _OverviewStatItem {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _OverviewStatItem({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
