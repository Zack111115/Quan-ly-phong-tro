import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/features/admin/operations/models/admin_system_statistics.dart';
import 'package:roomease/features/admin/operations/viewmodels/admin_statistics_view_model.dart';
import 'package:roomease/features/admin/shared/admin_formatters.dart';

/// Màn hình Thống kê doanh thu, dòng tiền và công suất phòng toàn hệ thống cho Admin.
class AdminStatisticsView extends StatefulWidget {
  final String currentLanguage;
  final AdminStatisticsViewModel? viewModel;

  const AdminStatisticsView({
    super.key,
    required this.currentLanguage,
    this.viewModel,
  });

  @override
  State<AdminStatisticsView> createState() => _AdminStatisticsViewState();
}

class _AdminStatisticsViewState extends State<AdminStatisticsView> {
  late final AdminStatisticsViewModel _viewModel;
  late final bool _ownsViewModel;

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _ownsViewModel = false;
    } else {
      _viewModel = AdminStatisticsViewModel();
      _ownsViewModel = true;
    }
  }

  @override
  void dispose() {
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
        if (_viewModel.isLoading && _viewModel.statistics == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (_viewModel.errorMessage != null && _viewModel.statistics == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 52, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(_viewModel.errorMessage!),
                  const SizedBox(height: 14),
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

        final stats = _viewModel.statistics ?? const AdminSystemStatistics();

        return RefreshIndicator(
          onRefresh: _viewModel.refresh,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildRevenueHero(stats),
              const SizedBox(height: 16),
              _buildMonthlyChartCard(stats),
              const SizedBox(height: 16),
              _buildCashflowCard(stats),
              const SizedBox(height: 16),
              _buildChargeBreakdownCard(stats),
              const SizedBox(height: 16),
              _buildPaymentMethodsCard(stats),
              const SizedBox(height: 16),
              _buildRoomOccupancyCard(stats),
              if (stats.topProperties.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildTopPropertiesCard(stats),
              ],
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRevenueHero(AdminSystemStatistics stats) {
    final growthPositive = stats.monthGrowthPercent >= 0;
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
              Expanded(
                child: Text(
                  _isVi
                      ? 'Tổng doanh thu đã xác nhận'
                      : 'Total Confirmed Revenue',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (growthPositive ? Colors.greenAccent : Colors.orangeAccent)
                      .withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      growthPositive
                          ? Icons.trending_up
                          : Icons.trending_down,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${growthPositive ? '+' : ''}${stats.monthGrowthPercent.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AdminFormatters.formatCurrency(stats.totalRevenue),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeroSubMetric(
                  label: _isVi ? 'Tháng này' : 'This Month',
                  value: AdminFormatters.formatShortCurrency(
                    stats.revenueThisMonth,
                    isVi: _isVi,
                  ),
                ),
              ),
              Expanded(
                child: _HeroSubMetric(
                  label: _isVi ? 'Tháng trước' : 'Last Month',
                  value: AdminFormatters.formatShortCurrency(
                    stats.revenueLastMonth,
                    isVi: _isVi,
                  ),
                ),
              ),
              Expanded(
                child: _HeroSubMetric(
                  label: _isVi ? 'Tỷ lệ thu' : 'Collection',
                  value: '${stats.collectionRate.toStringAsFixed(1)}%',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChartCard(AdminSystemStatistics stats) {
    final months = stats.monthlyRevenue;
    final maxRevenue = months.fold<int>(
      0,
      (maxVal, item) => math.max(maxVal, item.revenue),
    );

    return _SectionCard(
      title: _isVi ? 'Doanh thu 6 tháng gần nhất' : 'Last 6 Months Revenue',
      icon: Icons.bar_chart_rounded,
      child: months.isEmpty || maxRevenue == 0
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  _isVi
                      ? 'Chưa có giao dịch xác nhận trong 6 tháng qua.'
                      : 'No confirmed revenue in the last 6 months.',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          : SizedBox(
              height: 185,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: months.map((point) {
                  final ratio = maxRevenue == 0 ? 0.0 : point.revenue / maxRevenue;
                  final barHeight = math.max(8.0, ratio * 120);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            point.revenue > 0
                                ? AdminFormatters.formatShortCurrency(
                                    point.revenue,
                                    isVi: _isVi,
                                  )
                                : '0',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: barHeight,
                            width: 24,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.secondary,
                                  AppColors.primary,
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            point.shortLabel,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
    );
  }

  Widget _buildCashflowCard(AdminSystemStatistics stats) {
    return _SectionCard(
      title: _isVi ? 'Dòng tiền hóa đơn' : 'Invoice Cashflow',
      icon: Icons.account_balance_wallet_outlined,
      child: Column(
        children: [
          _MetricRow(
            label: _isVi ? 'Tổng giá trị phát hành' : 'Total Billed',
            value: AdminFormatters.formatCurrency(stats.totalBilled),
            color: AppColors.textPrimary,
          ),
          _MetricRow(
            label: _isVi ? 'Đã thanh toán' : 'Total Collected',
            value: AdminFormatters.formatCurrency(stats.totalCollected),
            color: AppColors.available,
          ),
          _MetricRow(
            label: _isVi ? 'Còn công nợ' : 'Outstanding Debt',
            value: AdminFormatters.formatCurrency(stats.totalDebt),
            color: AppColors.overdue,
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (stats.collectionRate / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.available,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChargeBreakdownCard(AdminSystemStatistics stats) {
    final total = stats.rentTotal +
        stats.electricityTotal +
        stats.waterTotal +
        stats.serviceTotal +
        stats.otherTotal;

    final items = [
      (
        _isVi ? 'Tiền phòng' : 'Rent',
        stats.rentTotal,
        AppColors.primary,
      ),
      (
        _isVi ? 'Tiền điện' : 'Electricity',
        stats.electricityTotal,
        Colors.amber.shade700,
      ),
      (
        _isVi ? 'Tiền nước' : 'Water',
        stats.waterTotal,
        Colors.lightBlue,
      ),
      (
        _isVi ? 'Dịch vụ' : 'Services',
        stats.serviceTotal,
        Colors.teal,
      ),
      (
        _isVi ? 'Phát sinh khác' : 'Other',
        stats.otherTotal,
        Colors.deepPurple,
      ),
    ];

    return _SectionCard(
      title: _isVi ? 'Cơ cấu khoản thu' : 'Charge Breakdown',
      icon: Icons.pie_chart_outline,
      child: Column(
        children: items.map((item) {
          final ratio = total == 0 ? 0.0 : item.$2 / total;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.$1,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      AdminFormatters.formatCurrency(item.$2),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: AppColors.background,
                    valueColor: AlwaysStoppedAnimation<Color>(item.$3),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPaymentMethodsCard(AdminSystemStatistics stats) {
    return _SectionCard(
      title: _isVi
          ? 'Phương thức & Trạng thái giao dịch'
          : 'Payment Methods & Status',
      icon: Icons.credit_score_outlined,
      child: Column(
        children: [
          _MetricRow(
            label: _isVi ? 'Tiền mặt' : 'Cash',
            value: AdminFormatters.formatCurrency(stats.cashAmount),
            color: AppColors.available,
          ),
          _MetricRow(
            label: _isVi ? 'Chuyển khoản' : 'Bank transfer',
            value: AdminFormatters.formatCurrency(stats.bankTransferAmount),
            color: AppColors.primary,
          ),
          const Divider(height: 18),
          Row(
            children: [
              Expanded(
                child: _StatusCountBox(
                  label: _isVi ? 'Xác nhận' : 'Confirmed',
                  count: stats.confirmedCount,
                  color: AppColors.available,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatusCountBox(
                  label: _isVi ? 'Chờ duyệt' : 'Pending',
                  count: stats.pendingCount,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatusCountBox(
                  label: _isVi ? 'Từ chối' : 'Rejected',
                  count: stats.rejectedCount,
                  color: AppColors.overdue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoomOccupancyCard(AdminSystemStatistics stats) {
    return _SectionCard(
      title: _isVi ? 'Công suất phòng toàn hệ thống' : 'System Room Occupancy',
      icon: Icons.meeting_room_outlined,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StatusCountBox(
                  label: _isVi ? 'Đang thuê' : 'Occupied',
                  count: stats.occupiedRooms,
                  color: AppColors.occupied,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatusCountBox(
                  label: _isVi ? 'Còn trống' : 'Available',
                  count: stats.availableRooms,
                  color: AppColors.available,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatusCountBox(
                  label: _isVi ? 'Bảo trì' : 'Maintenance',
                  count: stats.maintenanceRooms,
                  color: AppColors.overdue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (stats.occupancyRate / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopPropertiesCard(AdminSystemStatistics stats) {
    return _SectionCard(
      title: _isVi ? 'Nhà trọ doanh thu cao nhất' : 'Top Properties by Revenue',
      icon: Icons.emoji_events_outlined,
      child: Column(
        children: stats.topProperties.asMap().entries.map((entry) {
          final rank = entry.key + 1;
          final item = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Text(
                    '$rank',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.propertyName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        _isVi
                            ? '${item.paymentCount} giao dịch'
                            : '${item.paymentCount} payments',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  AdminFormatters.formatCurrency(item.revenue),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.available,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _HeroSubMetric extends StatelessWidget {
  final String label;
  final String value;

  const _HeroSubMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCountBox extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatusCountBox({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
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
}
