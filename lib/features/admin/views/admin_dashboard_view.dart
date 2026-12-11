import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/admin/accounts/viewmodels/admin_accounts_view_model.dart';
import 'package:roomease/features/admin/accounts/views/admin_accounts_view.dart';
import 'package:roomease/features/admin/dashboard/viewmodels/admin_dashboard_view_model.dart';
import 'package:roomease/features/admin/dashboard/views/admin_overview_tab.dart';
import 'package:roomease/features/admin/operations/viewmodels/admin_statistics_view_model.dart';
import 'package:roomease/features/admin/operations/viewmodels/admin_transactions_view_model.dart';
import 'package:roomease/features/admin/operations/views/admin_contracts_view.dart';
import 'package:roomease/features/admin/operations/views/admin_properties_view.dart';
import 'package:roomease/features/admin/operations/views/admin_transactions_view.dart';
import 'package:roomease/features/admin/settings/views/admin_settings_view.dart';
import 'package:roomease/features/admin/statistics/views/admin_statistics_view.dart';
import 'package:roomease/features/auth/viewmodels/auth_view_model.dart';

/// Màn hình chính của Quản trị viên (Admin), kết nối Tổng quan, Tài khoản, Giao dịch, Thống kê, Quản trị vận hành và Cài đặt.
class AdminDashboardView extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onChangeLanguage;
  final Future<void> Function() onLogout;

  final AdminDashboardViewModel? dashboardViewModel;
  final AdminAccountsViewModel? accountsViewModel;
  final AdminTransactionsViewModel? transactionsViewModel;
  final AdminStatisticsViewModel? statisticsViewModel;
  final AuthViewModel? authViewModel;

  const AdminDashboardView({
    super.key,
    required this.currentLanguage,
    required this.onChangeLanguage,
    required this.onLogout,
    this.dashboardViewModel,
    this.accountsViewModel,
    this.transactionsViewModel,
    this.statisticsViewModel,
    this.authViewModel,
  });

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  late final AdminDashboardViewModel _dashboardViewModel;
  late final AdminAccountsViewModel _accountsViewModel;
  late final AdminTransactionsViewModel _transactionsViewModel;
  late final AdminStatisticsViewModel _statisticsViewModel;
  late final AuthViewModel _authViewModel;

  late final bool _ownsDashboardVm;
  late final bool _ownsAccountsVm;
  late final bool _ownsTransactionsVm;
  late final bool _ownsStatisticsVm;
  late final bool _ownsAuthVm;

  int _selectedIndex = 0;

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    if (widget.dashboardViewModel != null) {
      _dashboardViewModel = widget.dashboardViewModel!;
      _ownsDashboardVm = false;
    } else {
      _dashboardViewModel = AdminDashboardViewModel();
      _ownsDashboardVm = true;
    }

    if (widget.accountsViewModel != null) {
      _accountsViewModel = widget.accountsViewModel!;
      _ownsAccountsVm = false;
    } else {
      _accountsViewModel = AdminAccountsViewModel();
      _ownsAccountsVm = true;
    }

    if (widget.transactionsViewModel != null) {
      _transactionsViewModel = widget.transactionsViewModel!;
      _ownsTransactionsVm = false;
    } else {
      _transactionsViewModel = AdminTransactionsViewModel();
      _ownsTransactionsVm = true;
    }

    if (widget.statisticsViewModel != null) {
      _statisticsViewModel = widget.statisticsViewModel!;
      _ownsStatisticsVm = false;
    } else {
      _statisticsViewModel = AdminStatisticsViewModel();
      _ownsStatisticsVm = true;
    }

    if (widget.authViewModel != null) {
      _authViewModel = widget.authViewModel!;
      _ownsAuthVm = false;
    } else {
      _authViewModel = AuthViewModel()..loadCurrentUser();
      _ownsAuthVm = true;
    }
  }

  @override
  void dispose() {
    if (_ownsDashboardVm) _dashboardViewModel.dispose();
    if (_ownsAccountsVm) _accountsViewModel.dispose();
    if (_ownsTransactionsVm) _transactionsViewModel.dispose();
    if (_ownsStatisticsVm) _statisticsViewModel.dispose();
    if (_ownsAuthVm) _authViewModel.dispose();
    super.dispose();
  }

  String _appBarTitle() {
    switch (_selectedIndex) {
      case 0:
        return _isVi ? 'Quản trị hệ thống' : 'Admin Overview';
      case 1:
        return _isVi ? 'Quản lý tài khoản' : 'User Accounts';
      case 2:
        return _isVi ? 'Hóa đơn & Giao dịch' : 'Invoices & Payments';
      case 3:
        return _isVi ? 'Thống kê hệ thống' : 'System Statistics';
      default:
        return 'RoomEase Admin';
    }
  }

  Future<void> _refreshCurrentTab() async {
    switch (_selectedIndex) {
      case 0:
        await _dashboardViewModel.refresh();
      case 1:
        await _accountsViewModel.refresh();
      case 2:
        await _transactionsViewModel.refresh();
      case 3:
        await _statisticsViewModel.refresh();
    }
  }

  void _openSettings() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminSettingsView(
          currentLanguage: widget.currentLanguage,
          onChangeLanguage: widget.onChangeLanguage,
          onLogout: widget.onLogout,
          authViewModel: _authViewModel,
        ),
      ),
    );
    if (mounted && _ownsAuthVm) {
      await _authViewModel.loadCurrentUser();
    }
  }

  void _openProperties() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminPropertiesView(
          currentLanguage: widget.currentLanguage,
        ),
      ),
    );
  }

  void _openContracts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminContractsView(
          currentLanguage: widget.currentLanguage,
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
              ? 'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản Quản trị?'
              : 'Are you sure you want to log out of Admin?',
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
    try {
      await widget.onLogout();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppErrorMessage.format(error, isVietnamese: _isVi)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _appBarTitle(),
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _isVi ? 'Làm mới' : 'Refresh',
            onPressed: _refreshCurrentTab,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            tooltip: _isVi ? 'Ngôn ngữ' : 'Language',
            icon: const Icon(Icons.language),
            onSelected: widget.onChangeLanguage,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'vi', child: Text('Tiếng Việt')),
              PopupMenuItem(value: 'en', child: Text('English')),
            ],
          ),
          AnimatedBuilder(
            animation: _authViewModel,
            builder: (context, _) {
              final avatarUrl = _authViewModel.currentUser?.avatarUrl;
              return IconButton(
                tooltip: _isVi ? 'Cài đặt' : 'Settings',
                onPressed: _openSettings,
                icon: avatarUrl != null && avatarUrl.isNotEmpty
                    ? CircleAvatar(
                        radius: 14,
                        backgroundImage: NetworkImage(avatarUrl),
                      )
                    : const Icon(Icons.settings_outlined),
              );
            },
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          AdminOverviewTab(
            viewModel: _dashboardViewModel,
            currentLanguage: widget.currentLanguage,
            onOpenAccounts: () => setState(() => _selectedIndex = 1),
            onOpenTransactions: () => setState(() => _selectedIndex = 2),
            onOpenStatistics: () => setState(() => _selectedIndex = 3),
            onOpenProperties: _openProperties,
            onOpenContracts: _openContracts,
          ),
          AdminAccountsView(
            currentLanguage: widget.currentLanguage,
            viewModel: _accountsViewModel,
          ),
          AdminTransactionsView(
            currentLanguage: widget.currentLanguage,
            viewModel: _transactionsViewModel,
          ),
          AdminStatisticsView(
            currentLanguage: widget.currentLanguage,
            viewModel: _statisticsViewModel,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: _isVi ? 'Tổng quan' : 'Overview',
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline),
            selectedIcon: const Icon(Icons.people),
            label: _isVi ? 'Tài khoản' : 'Accounts',
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long),
            label: _isVi ? 'Giao dịch' : 'Transactions',
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: _isVi ? 'Thống kê' : 'Statistics',
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: AnimatedBuilder(
        animation: _authViewModel,
        builder: (context, _) {
          final user = _authViewModel.currentUser;
          return SafeArea(
            child: Column(
              children: [
                UserAccountsDrawerHeader(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  currentAccountPicture: CircleAvatar(
                    backgroundColor: Colors.white,
                    backgroundImage:
                        user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty
                            ? NetworkImage(user.avatarUrl!)
                            : null,
                    child:
                        user?.avatarUrl == null || user!.avatarUrl!.isEmpty
                            ? const Icon(
                                Icons.admin_panel_settings,
                                color: AppColors.primary,
                                size: 32,
                              )
                            : null,
                  ),
                  accountName: Text(
                    user?.fullName.isNotEmpty == true
                        ? user!.fullName
                        : (_isVi ? 'Quản trị viên' : 'Administrator'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  accountEmail: Text(user?.email ?? 'RoomEase Admin'),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.dashboard_outlined),
                        title: Text(_isVi ? 'Tổng quan' : 'Overview'),
                        selected: _selectedIndex == 0,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 0);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.people_outline),
                        title: Text(_isVi ? 'Quản lý tài khoản' : 'Accounts'),
                        selected: _selectedIndex == 1,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 1);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: Text(
                          _isVi ? 'Hóa đơn & Giao dịch' : 'Invoices & Payments',
                        ),
                        selected: _selectedIndex == 2,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 2);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.bar_chart_outlined),
                        title: Text(_isVi ? 'Thống kê hệ thống' : 'Statistics'),
                        selected: _selectedIndex == 3,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 3);
                        },
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.apartment_outlined),
                        title: Text(
                          _isVi ? 'Nhà trọ & Phòng trọ' : 'Properties & Rooms',
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          _openProperties();
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(
                          _isVi
                              ? 'Hợp đồng & Yêu cầu xem phòng'
                              : 'Contracts & Requests',
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          _openContracts();
                        },
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.settings_outlined),
                        title: Text(_isVi ? 'Cài đặt' : 'Settings'),
                        onTap: () {
                          Navigator.pop(context);
                          _openSettings();
                        },
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.overdue),
                  title: Text(
                    _isVi ? 'Đăng xuất' : 'Log out',
                    style: const TextStyle(
                      color: AppColors.overdue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _confirmLogout();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
