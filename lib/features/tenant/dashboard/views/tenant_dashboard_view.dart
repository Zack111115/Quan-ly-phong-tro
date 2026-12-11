import 'package:material_ui/material_ui.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/core/localization/generated/app_localizations.dart';
import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/calendar/views/calendar_view.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/tenant/rooms/repositories/tenant_room_repository.dart';
import 'package:roomease/features/tenant/rooms/views/tenant_explore_rooms_view.dart';
import 'package:roomease/features/tenant/rooms/views/tenant_room_detail_view.dart';
import 'package:roomease/features/tenant/contracts/views/tenant_contract_detail_view.dart';
import 'package:roomease/features/tenant/contracts/views/tenant_contract_list_view.dart';
import 'package:roomease/features/tenant/dashboard/models/tenant_dashboard_model.dart';
import 'package:roomease/features/tenant/dashboard/viewmodels/tenant_dashboard_view_model.dart';
import 'package:roomease/features/tenant/invoices/views/tenant_invoice_detail_view.dart';
import 'package:roomease/features/tenant/invoices/views/tenant_invoice_list_view.dart';
import 'package:roomease/features/tenant/payments/views/tenant_payment_list_view.dart';
import 'package:roomease/features/tenant/settings/views/tenant_settings_view.dart';
import 'package:roomease/features/tenant/shared/tenant_formatters.dart';

class TenantDashboardView extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onChangeLanguage;
  final Future<void> Function() onLogout;

  const TenantDashboardView({
    super.key,
    required this.currentLanguage,
    required this.onChangeLanguage,
    required this.onLogout,
  });

  @override
  State<TenantDashboardView> createState() => _TenantDashboardViewState();
}

class _TenantDashboardViewState extends State<TenantDashboardView> {
  late final TenantDashboardViewModel _viewModel;

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = TenantDashboardViewModel();
    _viewModel.start();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _openContracts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TenantContractListView(currentLanguage: widget.currentLanguage),
      ),
    );
  }

  void _openInvoices({String initialFilter = 'all'}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TenantInvoiceListView(
          currentLanguage: widget.currentLanguage,
          initialFilter: initialFilter,
        ),
      ),
    );
  }

  void _openPayments() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TenantPaymentListView(currentLanguage: widget.currentLanguage),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TenantSettingsView(
          currentLanguage: widget.currentLanguage,
          onChangeLanguage: widget.onChangeLanguage,
          onLogout: widget.onLogout,
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_isVi ? 'Đăng xuất' : 'Log out'),
        content: Text(
          _isVi
              ? 'Bạn có chắc chắn muốn đăng xuất khỏi RoomEase không?'
              : 'Are you sure you want to log out of RoomEase?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_isVi ? 'Hủy' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_isVi ? 'Đăng xuất' : 'Log out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;
    await widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;

    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        final dashboard = _viewModel.dashboard;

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
                tooltip: _isVi ? 'Ngôn ngữ' : 'Language',
                icon: const Icon(Icons.language),
                onSelected: widget.onChangeLanguage,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'vi', child: Text('🇻🇳 Tiếng Việt')),
                  PopupMenuItem(value: 'en', child: Text('🇬🇧 English')),
                ],
              ),
              IconButton(
                tooltip: _isVi ? 'Tải lại' : 'Refresh',
                onPressed: _viewModel.loadDashboard,
                icon: const Icon(Icons.refresh),
              ),
              IconButton(
                tooltip: _isVi ? 'Hồ sơ & Cài đặt' : 'Profile & Settings',
                onPressed: _openSettings,
                icon: const CircleAvatar(
                  radius: 15,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.person, color: Colors.white, size: 18),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          drawer: _buildDrawer(context, localization, dashboard),
          body: _buildBody(dashboard),
        );
      },
    );
  }

  Widget _buildBody(TenantDashboardModel? dashboard) {
    if (_viewModel.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_viewModel.errorMessage != null) {
      return _buildError();
    }

    if (dashboard == null) {
      return Center(
        child: Text(
          _isVi ? 'Không có dữ liệu Dashboard.' : 'No dashboard data.',
        ),
      );
    }

    if (!dashboard.isLinked) {
      return _buildAvailableRoomsList();
    }

    return _buildDashboard(dashboard);
  }

  Widget _buildAvailableRoomsList() {
    return Column(
      children: [
        const SizedBox(height: 24),
        _sectionTitle(_isVi ? 'Phòng trọ công khai' : 'Available Rooms'),
        const SizedBox(height: 12),
        Expanded(
          child: StreamBuilder<List<RoomModel>>(
            stream: TenantRoomRepository().watchPublicRooms(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _isVi
                          ? 'Không thể tải danh sách phòng.'
                          : 'Unable to load rooms.',
                    ),
                  ),
                );
              }
              final rooms = snapshot.data ?? <RoomModel>[];
              if (rooms.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.meeting_room_outlined,
                        size: 64,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _isVi
                            ? 'Chưa có phòng trọ công khai nào.'
                            : 'No public rooms available.',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: rooms.length,
                itemBuilder: (context, index) {
                  final room = rooms[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: room.imageUrls.isNotEmpty
                            ? Image.network(
                                room.imageUrls.first,
                                width: 56,
                                height: 56,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stack) =>
                                    Container(
                                  width: 56,
                                  height: 56,
                                  color: AppColors.border,
                                  child: const Icon(
                                    Icons.meeting_room_outlined,
                                  ),
                                ),
                              )
                            : Container(
                                width: 56,
                                height: 56,
                                color: AppColors.border,
                                child: const Icon(
                                  Icons.meeting_room_outlined,
                                ),
                              ),
                      ),
                      title: Text(
                        '${room.roomCode} - ${room.name}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (room.propertyName.isNotEmpty)
                            Text(
                              room.propertyName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          if (room.propertyAddress.isNotEmpty)
                            Text(
                              room.propertyAddress,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${room.rentPrice.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')} đ',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TenantRoomDetailView(
                              room: room,
                              currentLanguage: widget.currentLanguage,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDashboard(TenantDashboardModel data) {
    return RefreshIndicator(
      onRefresh: () async => _viewModel.loadDashboard(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildWelcome(data),
          if (data.overdueInvoices > 0) ...[
            const SizedBox(height: 16),
            _buildAlertBanner(
              color: AppColors.overdue,
              icon: Icons.warning_amber_rounded,
              message: _isVi
                  ? 'Bạn có ${data.overdueInvoices} hóa đơn quá hạn cần thanh toán.'
                  : 'You have ${data.overdueInvoices} overdue invoice(s).',
              onTap: () => _openInvoices(initialFilter: 'overdue'),
            ),
          ] else if (data.daysUntilContractEnd >= 0 &&
              data.daysUntilContractEnd <= 30) ...[
            const SizedBox(height: 16),
            _buildAlertBanner(
              color: AppColors.pending,
              icon: Icons.event_available_outlined,
              message: _isVi
                  ? 'Hợp đồng còn ${data.daysUntilContractEnd} ngày nữa hết hạn.'
                  : 'Your contract expires in ${data.daysUntilContractEnd} day(s).',
              onTap: _openContracts,
            ),
          ],
          const SizedBox(height: 24),
          _sectionTitle(_isVi ? 'Tình hình thanh toán' : 'Payment overview'),
          const SizedBox(height: 12),
          _buildStatistics(data),
          const SizedBox(height: 24),
          _sectionTitle(_isVi ? 'Truy cập nhanh' : 'Quick actions'),
          const SizedBox(height: 12),
          _buildQuickActions(),
          if (data.recentInvoices.isNotEmpty) ...[
            const SizedBox(height: 24),
            _buildRecentInvoicesSection(data.recentInvoices),
          ],
          const SizedBox(height: 24),
          _buildRoomInformation(data),
          const SizedBox(height: 16),
          _buildContractInformation(data),
          const SizedBox(height: 16),
          _buildOwnerInformation(data),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildWelcome(TenantDashboardModel data) {
    return Container(
      padding: const EdgeInsets.all(20),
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
            _isVi ? 'Xin chào,' : 'Welcome,',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            data.tenantName.isEmpty
                ? (_isVi ? 'Người thuê' : 'Tenant')
                : data.tenantName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.apartment_outlined,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  data.propertyName.isEmpty
                      ? (_isVi
                            ? 'Chào mừng đến với RoomEase'
                            : 'Welcome to RoomEase')
                      : (data.roomName.isEmpty
                            ? data.propertyName
                            : '${data.propertyName} • ${data.roomName}'),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ],
          ),
          if (data.propertyAddress.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: Colors.white70,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    data.propertyAddress,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAlertBanner({
    required Color color,
    required IconData icon,
    required String message,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right, color: color),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics(TenantDashboardModel data) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: [
        _buildStatCard(
          title: _isVi ? 'Hóa đơn chưa trả' : 'Unpaid invoices',
          value: '${data.unpaidInvoices}',
          icon: Icons.receipt_long_outlined,
          color: AppColors.pending,
          onTap: () => _openInvoices(initialFilter: 'unpaid'),
        ),
        _buildStatCard(
          title: _isVi ? 'Phiếu chờ xác nhận' : 'Pending payments',
          value: '${data.pendingPayments}',
          icon: Icons.pending_actions,
          color: AppColors.occupied,
          onTap: _openPayments,
        ),
        _buildStatCard(
          title: _isVi ? 'Công nợ' : 'Balance due',
          value: TenantFormatters.formatCurrency(data.outstandingDebt),
          icon: Icons.account_balance_wallet_outlined,
          color: data.hasOutstandingDebt
              ? AppColors.overdue
              : AppColors.available,
          onTap: () => _openInvoices(),
        ),
        _buildStatCard(
          title: _isVi ? 'Hợp đồng hiệu lực' : 'Active contracts',
          value: '${data.totalContracts}',
          icon: Icons.description_outlined,
          color: AppColors.available,
          onTap: _openContracts,
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 24),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _quickActionItem(
            icon: Icons.receipt_long_outlined,
            label: _isVi ? 'Hóa đơn' : 'Invoices',
            onTap: () => _openInvoices(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickActionItem(
            icon: Icons.payments_outlined,
            label: _isVi ? 'Thanh toán' : 'Payments',
            onTap: _openPayments,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickActionItem(
            icon: Icons.description_outlined,
            label: _isVi ? 'Hợp đồng' : 'Contracts',
            onTap: _openContracts,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickActionItem(
            icon: Icons.person_outline,
            label: _isVi ? 'Hồ sơ' : 'Profile',
            onTap: _openSettings,
          ),
        ),
      ],
    );
  }

  Widget _quickActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentInvoicesSection(List<InvoiceModel> invoices) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionTitle(_isVi ? 'Hóa đơn gần đây' : 'Recent invoices'),
            TextButton(
              onPressed: () => _openInvoices(),
              child: Text(_isVi ? 'Xem tất cả' : 'View all'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...invoices.map((invoice) {
          final isUnpaid = invoice.remainingAmount > 0;
          final color = invoice.displayStatus == InvoiceStatus.overdue
              ? AppColors.overdue
              : (isUnpaid ? AppColors.pending : AppColors.available);

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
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
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(Icons.receipt_outlined, color: color),
              ),
              title: Text(
                '${invoice.invoiceCode} (${invoice.billingMonth}/${invoice.billingYear})',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                isUnpaid
                    ? (_isVi
                          ? 'Còn lại: ${TenantFormatters.formatCurrency(invoice.remainingAmount)}'
                          : 'Due: ${TenantFormatters.formatCurrency(invoice.remainingAmount)}')
                    : (_isVi ? 'Đã thanh toán' : 'Paid'),
                style: TextStyle(color: color, fontWeight: FontWeight.w500),
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildRoomInformation(TenantDashboardModel data) {
    return _buildSection(
      title: _isVi ? 'Thông tin phòng' : 'Room information',
      icon: Icons.home_outlined,
      child: Column(
        children: [
          _buildInfoRow(
            _isVi ? 'Nhà trọ' : 'Property',
            data.propertyName.isEmpty
                ? (_isVi ? 'Chưa có thông tin' : 'Unavailable')
                : data.propertyName,
          ),
          if (data.propertyAddress.isNotEmpty)
            _buildInfoRow(_isVi ? 'Địa chỉ' : 'Address', data.propertyAddress),
          _buildInfoRow(
            _isVi ? 'Phòng' : 'Room',
            data.roomName.isEmpty
                ? (_isVi ? 'Chưa được xếp phòng' : 'Unassigned')
                : data.roomName,
          ),
          if (data.roomFloor != null)
            _buildInfoRow(
              _isVi ? 'Tầng' : 'Floor',
              _isVi ? 'Tầng ${data.roomFloor}' : 'Floor ${data.roomFloor}',
            ),
          if (data.roomArea != null && data.roomArea! > 0)
            _buildInfoRow(
              _isVi ? 'Diện tích' : 'Area',
              '${TenantFormatters.formatNumber(data.roomArea!)} m²',
            ),
          _buildInfoRow(
            _isVi ? 'Tiền thuê' : 'Monthly rent',
            TenantFormatters.formatCurrency(data.monthlyRent),
            showDivider: false,
          ),
        ],
      ),
    );
  }

  Widget _buildContractInformation(TenantDashboardModel data) {
    return _buildSection(
      title: _isVi ? 'Hợp đồng thuê' : 'Rental contract',
      icon: Icons.assignment_outlined,
      trailing: data.activeContract != null
          ? TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TenantContractDetailView(
                      contract: data.activeContract!,
                      currentLanguage: widget.currentLanguage,
                    ),
                  ),
                );
              },
              child: Text(_isVi ? 'Chi tiết' : 'Details'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(
            _isVi ? 'Trạng thái' : 'Status',
            data.hasContract
                ? (_isVi ? 'Đang có hiệu lực' : 'Active')
                : (_isVi ? 'Chưa có hợp đồng' : 'No active contract'),
          ),
          _buildInfoRow(
            _isVi ? 'Ngày kết thúc' : 'End date',
            data.contractEndDate == null
                ? (_isVi ? 'Chưa có thông tin' : 'Unavailable')
                : TenantFormatters.formatDate(data.contractEndDate),
            showDivider: false,
          ),
        ],
      ),
    );
  }

  Widget _buildOwnerInformation(TenantDashboardModel data) {
    return _buildSection(
      title: _isVi ? 'Chủ nhà trọ' : 'Landlord',
      icon: Icons.person_outline,
      child: Column(
        children: [
          _buildInfoRow(
            _isVi ? 'Họ tên' : 'Full name',
            data.ownerName.isEmpty
                ? (_isVi ? 'Chưa có thông tin' : 'Unavailable')
                : data.ownerName,
            showDivider:
                data.ownerPhone.isNotEmpty || data.ownerEmail.isNotEmpty,
          ),
          if (data.ownerPhone.isNotEmpty)
            _buildInfoRow(
              _isVi ? 'Số điện thoại' : 'Phone',
              data.ownerPhone,
              showDivider: data.ownerEmail.isNotEmpty,
            ),
          if (data.ownerEmail.isNotEmpty)
            _buildInfoRow('Email', data.ownerEmail, showDivider: false),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 54),
            const SizedBox(height: 12),
            Text(
              _isVi
                  ? 'Không thể tải dữ liệu Dashboard'
                  : 'Unable to load dashboard data',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            const SizedBox(height: 8),
            Text(
              AppErrorMessage.format(
                _viewModel.errorMessage ?? '',
                isVietnamese: _isVi,
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _viewModel.loadDashboard,
              icon: const Icon(Icons.refresh),
              label: Text(_isVi ? 'Thử lại' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(
    BuildContext context,
    AppLocalizations localization,
    TenantDashboardModel? data,
  ) {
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
                    radius: 26,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.home_work_outlined,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'RoomEase',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    data?.tenantName.isNotEmpty == true
                        ? data!.tenantName
                        : (_isVi ? 'Tài khoản Người thuê' : 'Tenant Account'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (data?.userEmail.isNotEmpty == true) ...[
                    const SizedBox(height: 2),
                    Text(
                      data!.userEmail,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  _drawerItem(
                    icon: Icons.dashboard_outlined,
                    title: localization.dashboard,
                    selected: true,
                    onTap: () => Navigator.pop(context),
                  ),
                  _drawerItem(
                    icon: Icons.description_outlined,
                    title: _isVi ? 'Phòng & Hợp đồng' : 'Room & Contracts',
                    onTap: () {
                      Navigator.pop(context);
                      _openContracts();
                    },
                  ),
                  _drawerItem(
                    icon: Icons.explore_outlined,
                    title: _isVi ? 'Khám phá phòng trọ' : 'Explore Rooms',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TenantExploreRoomsView(
                            currentLanguage: widget.currentLanguage,
                          ),
                        ),
                      );
                    },
                  ),
                  _drawerItem(
                    icon: Icons.calendar_today_outlined,
                    title: _isVi ? 'Lịch thu & Bảo trì' : 'Calendar',
                    onTap: () {
                      Navigator.pop(context);
                      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CalendarView(
                            currentLanguage: widget.currentLanguage,
                            uid: uid,
                          ),
                        ),
                      );
                    },
                  ),
                  _drawerItem(
                    icon: Icons.receipt_long_outlined,
                    title: localization.invoices,
                    onTap: () {
                      Navigator.pop(context);
                      _openInvoices();
                    },
                  ),
                  _drawerItem(
                    icon: Icons.payments_outlined,
                    title: localization.payments,
                    onTap: () {
                      Navigator.pop(context);
                      _openPayments();
                    },
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  _drawerItem(
                    icon: Icons.settings_outlined,
                    title: localization.settings,
                    onTap: () {
                      Navigator.pop(context);
                      _openSettings();
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            _drawerItem(
              icon: Icons.logout,
              title: localization.logout,
              iconColor: AppColors.overdue,
              onTap: () async {
                Navigator.pop(context);
                await _confirmLogout();
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem({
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

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool showDivider = true}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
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
        ),
        if (showDivider) const Divider(height: 1, color: AppColors.border),
      ],
    );
  }
}
