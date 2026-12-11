import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/calendar/views/calendar_view.dart';
import 'package:roomease/features/owner/statistics/views/statistics_view.dart';
import 'package:roomease/features/owner/settings/views/settings_view.dart';
import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/core/localization/generated/app_localizations.dart';

import 'package:roomease/features/owner/dashboard/models/dashboard_model.dart';
import 'package:roomease/features/owner/dashboard/viewmodels/dashboard_view_model.dart';

import 'package:roomease/features/owner/payments/views/payment_list_view.dart';
import 'package:roomease/features/owner/properties/views/property_list_view.dart';
import 'package:roomease/features/owner/rooms/views/room_list_view.dart';
import 'package:roomease/features/owner/tenants/views/tenant_list_view.dart';
import 'package:roomease/features/owner/contracts/views/contract_list_view.dart';
import 'package:roomease/features/owner/invoices/views/invoice_list_view.dart';

class OwnerDashboardView extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onChangeLanguage;
  final Future<void> Function() onLogout;

  const OwnerDashboardView({
    super.key,
    required this.currentLanguage,
    required this.onChangeLanguage,
    required this.onLogout,
  });

  @override
  State<OwnerDashboardView> createState() => _OwnerDashboardViewState();
}

class _OwnerDashboardViewState extends State<OwnerDashboardView> {
  late final DashboardViewModel _viewModel;

  bool get _isVietnamese => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = DashboardViewModel();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'RoomEase',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Language',
            icon: const Icon(Icons.language),
            onSelected: widget.onChangeLanguage,
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'vi', child: Text('🇻🇳 Tiếng Việt')),
              const PopupMenuItem(value: 'en', child: Text('🇬🇧 English')),
            ],
          ),
          const SizedBox(width: 8),
          const CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.primary,
            child: Icon(Icons.person, color: Colors.white, size: 19),
          ),
          const SizedBox(width: 16),
        ],
      ),
      drawer: _buildDrawer(context, localization),
      body: StreamBuilder<DashboardModel>(
        stream: _viewModel.dashboardStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error);
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final dashboard = snapshot.data;

          if (dashboard == null) {
            return _buildEmptyState();
          }

          return _buildDashboardContent(dashboard);
        },
      ),
    );
  }

  // =====================================================
  // DASHBOARD CONTENT
  // =====================================================

  Widget _buildDashboardContent(DashboardModel dashboard) {
    return RefreshIndicator(
      onRefresh: () async {
        setState(() {
          _viewModel.refresh();
        });
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeCard(),

            const SizedBox(height: 24),

            _sectionTitle(_isVietnamese ? 'Tổng quan' : 'Overview'),

            const SizedBox(height: 14),

            _buildStatistics(dashboard),

            const SizedBox(height: 24),

            _buildRevenueCard(dashboard),

            const SizedBox(height: 16),

            _buildDebtCard(dashboard),

            const SizedBox(height: 24),

            _sectionTitle(
              _isVietnamese ? 'Tình hình quản lý' : 'Management overview',
            ),

            const SizedBox(height: 14),

            _buildManagementSummary(dashboard),

            const SizedBox(height: 24),

            _buildQuickActions(context),

            const SizedBox(height: 24),

            _buildRecentActivities(dashboard),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  // =====================================================
  // WELCOME CARD
  // =====================================================

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isVietnamese ? 'Xin chào, Chủ nhà!' : 'Welcome, Owner!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            _isVietnamese
                ? 'Chúc bạn một ngày làm việc hiệu quả.'
                : 'Have a productive day.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                _formatCurrentDate(),
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =====================================================
  // STATISTICS
  // =====================================================

  Widget _buildStatistics(DashboardModel dashboard) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.45,
      children: [
        _statCard(
          title: _isVietnamese ? 'Tổng số phòng' : 'Total rooms',
          value: dashboard.totalRooms.toString(),
          icon: Icons.meeting_room_outlined,
          color: AppColors.primary,
        ),

        _statCard(
          title: _isVietnamese ? 'Phòng đang thuê' : 'Occupied rooms',
          value: dashboard.occupiedRooms.toString(),
          icon: Icons.people_outline,
          color: AppColors.occupied,
        ),

        _statCard(
          title: _isVietnamese ? 'Phòng trống' : 'Available rooms',
          value: dashboard.availableRooms.toString(),
          icon: Icons.door_front_door_outlined,
          color: AppColors.available,
        ),

        _statCard(
          title: _isVietnamese ? 'Đang bảo trì' : 'Maintenance',
          value: dashboard.maintenanceRooms.toString(),
          icon: Icons.build_outlined,
          color: AppColors.pending,
        ),
      ],
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 23),

          Text(
            value,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          Text(
            title,
            maxLines: 1,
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

  // =====================================================
  // REVENUE
  // =====================================================

  Widget _buildRevenueCard(DashboardModel dashboard) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _isVietnamese ? 'Doanh thu tháng này' : 'Monthly revenue',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Text(
            '${_formatCurrency(dashboard.revenueThisMonth)} đ',
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            _isVietnamese
                ? 'Tổng các phiếu thanh toán đã xác nhận trong tháng'
                : 'Total confirmed payments this month',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // DEBT
  // =====================================================

  Widget _buildDebtCard(DashboardModel dashboard) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_outlined, color: AppColors.overdue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _isVietnamese ? 'Tổng công nợ còn lại' : 'Outstanding debt',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            '${_formatCurrency(dashboard.outstandingDebt)} đ',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.overdue,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            _isVietnamese
                ? '${dashboard.unpaidInvoices} hóa đơn còn tiền chưa thu'
                : '${dashboard.unpaidInvoices} invoices with outstanding balance',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // MANAGEMENT SUMMARY
  // =====================================================

  Widget _buildManagementSummary(DashboardModel dashboard) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _summaryRow(
            icon: Icons.pie_chart_outline,
            title: _isVietnamese ? 'Tỷ lệ lấp đầy' : 'Occupancy rate',
            value: '${(dashboard.occupancyRate * 100).toStringAsFixed(1)}%',
          ),

          const Divider(height: 22),

          _summaryRow(
            icon: Icons.people_outline,
            title: _isVietnamese ? 'Người thuê đang ở' : 'Active tenants',
            value: dashboard.activeTenants.toString(),
          ),

          const Divider(height: 22),

          _summaryRow(
            icon: Icons.description_outlined,
            title: _isVietnamese
                ? 'Hợp đồng sắp hết hạn'
                : 'Expiring contracts',
            value: dashboard.expiringContracts.toString(),
          ),

          const Divider(height: 22),

          _summaryRow(
            icon: Icons.receipt_long_outlined,
            title: _isVietnamese ? 'Hóa đơn còn nợ' : 'Unpaid invoices',
            value: dashboard.unpaidInvoices.toString(),
          ),

          const Divider(height: 22),

          _summaryRow(
            icon: Icons.pending_actions_outlined,
            title: _isVietnamese
                ? 'Phiếu thu chờ xác nhận'
                : 'Pending payments',
            value: dashboard.pendingPayments.toString(),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 21),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
        ),

        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // QUICK ACTIONS
  // =====================================================

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(_isVietnamese ? 'Truy cập nhanh' : 'Quick actions'),

        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: _quickAction(
                icon: Icons.people_outline,
                title: _isVietnamese ? 'Người thuê' : 'Tenants',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TenantListView()),
                  );
                },
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: _quickAction(
                icon: Icons.meeting_room_outlined,
                title: _isVietnamese ? 'Phòng trọ' : 'Rooms',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RoomListView()),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 25),

            const SizedBox(height: 8),

            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // RECENT ACTIVITIES
  // =====================================================

  Widget _buildRecentActivities(DashboardModel dashboard) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          _isVietnamese ? 'Hoạt động gần đây' : 'Recent activities',
        ),

        const SizedBox(height: 12),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: dashboard.recentActivities.isEmpty
              ? _buildNoActivity()
              : Column(
                  children: dashboard.recentActivities.map((activity) {
                    return _activityItem(activity);
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _activityItem(DashboardActivity activity) {
    final IconData icon;
    final String description;

    switch (activity.type) {
      case 'room':
        icon = Icons.meeting_room_outlined;
        description = _isVietnamese
            ? 'Phòng: ${activity.title}'
            : 'Room: ${activity.title}';
        break;

      case 'contract':
        icon = Icons.description_outlined;
        description = _isVietnamese
            ? 'Hợp đồng: ${activity.title}'
            : 'Contract: ${activity.title}';
        break;

      case 'invoice':
        icon = Icons.receipt_long_outlined;
        description = _isVietnamese
            ? 'Hóa đơn: ${activity.title}'
            : 'Invoice: ${activity.title}';
        break;

      case 'payment':
        icon = Icons.payments_outlined;
        description = _isVietnamese
            ? 'Thanh toán: ${activity.title}'
            : 'Payment: ${activity.title}';
        break;

      default:
        icon = Icons.history;
        description = activity.title;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 21),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              description,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
            ),
          ),

          const SizedBox(width: 8),

          Text(
            _formatActivityDate(activity.date),
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoActivity() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        children: [
          Icon(
            Icons.history,
            size: 35,
            color: AppColors.textSecondary.withValues(alpha: 0.6),
          ),

          const SizedBox(height: 10),

          Text(
            _isVietnamese ? 'Chưa có hoạt động nào.' : 'No recent activities.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // LOADING / ERROR / EMPTY
  // =====================================================

  Widget _buildErrorState(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 45, color: Colors.red),

            const SizedBox(height: 12),

            Text(
              _isVietnamese
                  ? 'Không thể tải dữ liệu Dashboard.'
                  : 'Unable to load dashboard data.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 8),

            Text(
              _isVietnamese
                  ? 'Vui lòng kiểm tra kết nối và quyền truy cập Firestore.'
                  : 'Please check your connection and Firestore permissions.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),

            if (error != null) ...[
              const SizedBox(height: 8),
              Text(
                AppErrorMessage.format(error, isVietnamese: _isVietnamese),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],

            const SizedBox(height: 16),

            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _viewModel.refresh();
                });
              },
              icon: const Icon(Icons.refresh),
              label: Text(_isVietnamese ? 'Thử lại' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Text(
        _isVietnamese ? 'Chưa có dữ liệu Dashboard.' : 'No dashboard data.',
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }

  // =====================================================
  // DRAWER
  // =====================================================

  Widget _buildDrawer(BuildContext context, AppLocalizations localization) {
    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(color: AppColors.primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 27,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.home_work_outlined,
                      color: AppColors.primary,
                      size: 30,
                    ),
                  ),

                  const SizedBox(height: 14),

                  const Text(
                    'RoomEase',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    _isVietnamese
                        ? 'Quản lý nhà trọ thông minh'
                        : 'Smart Rental Management',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Owner Account',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  _drawerItem(
                    context,
                    icon: Icons.dashboard_outlined,
                    title: localization.dashboard,
                    selected: true,
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),

                  _drawerItem(
                    context,
                    icon: Icons.apartment_outlined,
                    title: localization.properties,
                    onTap: () {
                      _navigateTo(context, const PropertyListView());
                    },
                  ),

                  _drawerItem(
                    context,
                    icon: Icons.meeting_room_outlined,
                    title: localization.rooms,
                    onTap: () {
                      _navigateTo(context, const RoomListView());
                    },
                  ),

                  _drawerItem(
                    context,
                    icon: Icons.people_outline,
                    title: localization.tenants,
                    onTap: () {
                      _navigateTo(context, const TenantListView());
                    },
                  ),

                  const Divider(indent: 20, endIndent: 20),

                  _drawerItem(
                    context,
                    icon: Icons.description_outlined,
                    title: localization.contracts,
                    onTap: () {
                      _navigateTo(context, const ContractListView());
                    },
                  ),

                  _drawerItem(
                    context,
                    icon: Icons.receipt_long_outlined,
                    title: localization.invoices,
                    onTap: () {
                      _navigateTo(context, const InvoiceListView());
                    },
                  ),

                  _drawerItem(
                    context,
                    icon: Icons.payments_outlined,
                    title: localization.payments,
                    onTap: () {
                      _navigateTo(context, const PaymentListView());
                    },
                  ),

                  _drawerItem(
                    context,
                    icon: Icons.analytics_outlined,
                    title: _isVietnamese ? 'Thống kê' : 'Analytics',
                    onTap: () {
                      _navigateTo(context, const StatisticsView());
                    },
                  ),

                  _drawerItem(
                    context,
                    icon: Icons.calendar_today_outlined,
                    title: _isVietnamese ? 'Lịch thu & Bảo trì' : 'Calendar',
                    onTap: () {
                      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                      _navigateTo(
                        context,
                        CalendarView(
                          currentLanguage: widget.currentLanguage,
                          uid: uid,
                          ownerId: uid,
                        ),
                      );
                    },
                  ),

                  _drawerItem(
                    context,
                    icon: Icons.settings_outlined,
                    title: localization.settings,
                    onTap: () {
                      _navigateTo(
                        context,
                        SettingsView(
                          currentLanguage: widget.currentLanguage,
                          onChangeLanguage: widget.onChangeLanguage,
                          onLogout: widget.onLogout,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            _drawerItem(
              context,
              icon: Icons.logout,
              title: localization.logout,
              iconColor: AppColors.overdue,
              onTap: () async {
                Navigator.pop(context);
                await _confirmLogout(context);
              },
            ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool selected = false,
    Color? iconColor,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 22),
      leading: Icon(
        icon,
        color:
            iconColor ??
            (selected ? AppColors.primary : AppColors.textSecondary),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: selected ? AppColors.primary : AppColors.textPrimary,
        ),
      ),
      selected: selected,
      selectedTileColor: AppColors.primary.withValues(alpha: 0.07),
      onTap: onTap,
    );
  }

  // =====================================================
  // NAVIGATION
  // =====================================================

  void _navigateTo(BuildContext context, Widget page) {
    Navigator.pop(context);

    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  // =====================================================
  // LOGOUT
  // =====================================================

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(_isVietnamese ? 'Đăng xuất' : 'Log out'),
          content: Text(
            _isVietnamese
                ? 'Bạn có chắc chắn muốn đăng xuất khỏi RoomEase không?'
                : 'Are you sure you want to log out of RoomEase?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: Text(_isVietnamese ? 'Hủy' : 'Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(_isVietnamese ? 'Đăng xuất' : 'Log out'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || shouldLogout != true) {
      return;
    }

    try {
      await widget.onLogout();
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVietnamese
                ? 'Đăng xuất thất bại. Vui lòng thử lại.'
                : 'Log out failed. Please try again.',
          ),
        ),
      );
    }
  }

  // =====================================================
  // FORMAT
  // =====================================================

  String _formatCurrency(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
  }

  String _formatCurrentDate() {
    final now = DateTime.now();

    return '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}';
  }

  String _formatActivityDate(DateTime? date) {
    if (date == null) return '';

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0 && date.day == now.day) {
      return _isVietnamese ? 'Hôm nay' : 'Today';
    }

    if (difference.inDays == 1 ||
        (date.day == now.subtract(const Duration(days: 1)).day &&
            date.month == now.month &&
            date.year == now.year)) {
      return _isVietnamese ? 'Hôm qua' : 'Yesterday';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}';
  }
}
