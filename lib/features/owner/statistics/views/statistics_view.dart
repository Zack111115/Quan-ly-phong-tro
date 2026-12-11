import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';

import 'package:roomease/features/owner/statistics/models/statistics_model.dart';
import 'package:roomease/features/owner/statistics/viewmodels/statistics_view_model.dart';

class StatisticsView extends StatefulWidget {
  const StatisticsView({super.key});

  @override
  State<StatisticsView> createState() => _StatisticsViewState();
}

class _StatisticsViewState extends State<StatisticsView> {
  late final StatisticsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = StatisticsViewModel();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Thống kê doanh thu',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: AppColors.surface,
        actions: [
          IconButton(
            tooltip: 'Tải lại',
            onPressed: () {
              setState(() {
                _viewModel.refresh();
              });
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: StreamBuilder<StatisticsModel>(
        stream: _viewModel.statisticsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildError(snapshot.error);
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final statistics = snapshot.data;

          if (statistics == null) {
            return const Center(child: Text('Chưa có dữ liệu thống kê.'));
          }

          return _buildContent(statistics);
        },
      ),
    );
  }

  // =====================================================
  // MAIN CONTENT
  // =====================================================

  Widget _buildContent(StatisticsModel statistics) {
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
            _buildRevenueHeroCard(statistics),

            const SizedBox(height: 24),

            _sectionTitle('Biểu đồ doanh thu 6 tháng gần nhất'),

            const SizedBox(height: 14),

            _buildRevenueChart(statistics),

            const SizedBox(height: 24),

            _sectionTitle('Dòng tiền & Công nợ'),

            const SizedBox(height: 14),

            _buildCashflowCard(statistics),

            const SizedBox(height: 24),

            _sectionTitle('Cơ cấu nguồn thu'),

            const SizedBox(height: 14),

            _buildRevenueBreakdownCard(statistics),

            const SizedBox(height: 24),

            _sectionTitle('Phương thức thanh toán'),

            const SizedBox(height: 14),

            _buildPaymentMethodsCard(statistics),

            const SizedBox(height: 20),
          ],
        ),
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

  // =====================================================
  // 1. HERO CARD - DOANH THU THÁNG NÀY
  // =====================================================

  Widget _buildRevenueHeroCard(StatisticsModel statistics) {
    final growth = statistics.growthPercentage;
    final isPositive = growth != null && growth >= 0;

    return Container(
      width: double.infinity,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Doanh thu tháng này',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (growth != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive
                            ? Icons.trending_up
                            : Icons.trending_down,
                        color: Colors.white,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${isPositive ? '+' : ''}${growth.toStringAsFixed(1)}%',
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

          const SizedBox(height: 10),

          Text(
            '${_formatCurrency(statistics.thisMonthRevenue)} đ',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          Divider(color: Colors.white.withValues(alpha: 0.22), height: 1),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _heroSubMetric(
                  label: 'Tháng trước',
                  value: '${_formatCurrency(statistics.lastMonthRevenue)} đ',
                ),
              ),
              Expanded(
                child: _heroSubMetric(
                  label: 'TB / tháng (6T)',
                  value:
                      '${_formatCurrency(statistics.averageMonthlyRevenue)} đ',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroSubMetric({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // 2. BIỂU ĐỒ DOANH THU 6 THÁNG
  // =====================================================

  Widget _buildRevenueChart(StatisticsModel statistics) {
    final months = statistics.monthlyRevenues;
    final maxRevenue = statistics.maxMonthlyRevenue;
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: months.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Chưa có dữ liệu doanh thu.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Tổng doanh thu tích lũy',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '${_formatCurrency(statistics.totalRevenue)} đ',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                SizedBox(
                  height: 185,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: months.map((item) {
                      final ratio = maxRevenue == 0
                          ? 0.0
                          : item.revenue / maxRevenue;
                      final barHeight = (ratio * 115).clamp(6.0, 115.0);
                      final isCurrentMonth =
                          item.month == now.month && item.year == now.year;

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                _formatShortCurrency(item.revenue),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: isCurrentMonth
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isCurrentMonth
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Container(
                                height: item.revenue == 0 ? 6 : barHeight,
                                width: 26,
                                decoration: BoxDecoration(
                                  color: item.revenue == 0
                                      ? AppColors.border
                                      : (isCurrentMonth
                                          ? AppColors.primary
                                          : AppColors.primary
                                              .withValues(alpha: 0.55)),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(8),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'T${item.month}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isCurrentMonth
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  color: isCurrentMonth
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
    );
  }

  // =====================================================
  // 3. DÒNG TIỀN & CÔNG NỢ
  // =====================================================

  Widget _buildCashflowCard(StatisticsModel statistics) {
    final collectionPercent = (statistics.collectionRate * 100).toStringAsFixed(
      1,
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _cashflowItem(
                  label: 'Tổng phát hành',
                  value: '${_formatCurrency(statistics.totalBilled)} đ',
                  color: AppColors.textPrimary,
                ),
              ),
              Expanded(
                child: _cashflowItem(
                  label: 'Đã thu',
                  value: '${_formatCurrency(statistics.totalCollected)} đ',
                  color: AppColors.available,
                ),
              ),
              Expanded(
                child: _cashflowItem(
                  label: 'Công nợ',
                  value: '${_formatCurrency(statistics.outstandingDebt)} đ',
                  color: AppColors.overdue,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tỷ lệ thu hồi công nợ',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '$collectionPercent%',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: statistics.collectionRate,
              minHeight: 9,
              backgroundColor: AppColors.background,
              color: AppColors.available,
            ),
          ),

          const SizedBox(height: 14),

          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _invoiceChip(
                'Đã thanh toán: ${statistics.paidInvoices}',
                AppColors.available,
              ),
              _invoiceChip(
                'Chờ thanh toán: ${statistics.unpaidInvoices}',
                AppColors.pending,
              ),
              _invoiceChip(
                'Quá hạn: ${statistics.overdueInvoices}',
                AppColors.overdue,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cashflowItem({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _invoiceChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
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

  // =====================================================
  // 4. CƠ CẤU NGUỒN THU
  // =====================================================

  Widget _buildRevenueBreakdownCard(StatisticsModel statistics) {
    final total = statistics.totalBreakdownRevenue;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: total == 0
          ? const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Chưa có dữ liệu hóa đơn để phân tích nguồn thu.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ),
            )
          : Column(
              children: [
                _breakdownRow(
                  icon: Icons.home_outlined,
                  label: 'Tiền thuê phòng',
                  amount: statistics.rentRevenue,
                  total: total,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 14),
                _breakdownRow(
                  icon: Icons.bolt_outlined,
                  label: 'Tiền điện',
                  amount: statistics.electricityRevenue,
                  total: total,
                  color: AppColors.pending,
                ),
                const SizedBox(height: 14),
                _breakdownRow(
                  icon: Icons.water_drop_outlined,
                  label: 'Tiền nước',
                  amount: statistics.waterRevenue,
                  total: total,
                  color: AppColors.occupied,
                ),
                const SizedBox(height: 14),
                _breakdownRow(
                  icon: Icons.miscellaneous_services_outlined,
                  label: 'Dịch vụ & phát sinh',
                  amount: statistics.serviceAndOtherRevenue,
                  total: total,
                  color: AppColors.available,
                ),
              ],
            ),
    );
  }

  Widget _breakdownRow({
    required IconData icon,
    required String label,
    required int amount,
    required int total,
    required Color color,
  }) {
    final ratio = total == 0 ? 0.0 : (amount / total).clamp(0.0, 1.0);
    final percent = (ratio * 100).toStringAsFixed(1);

    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              '${_formatCurrency(amount)} đ ($percent%)',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: AppColors.background,
            color: color,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // 5. PHƯƠNG THỨC THANH TOÁN
  // =====================================================

  Widget _buildPaymentMethodsCard(StatisticsModel statistics) {
    final totalConfirmed =
        statistics.bankTransferRevenue + statistics.cashRevenue;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: totalConfirmed == 0
          ? const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Chưa có giao dịch thanh toán đã xác nhận.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ),
            )
          : Column(
              children: [
                _methodRow(
                  icon: Icons.account_balance_outlined,
                  title: 'Chuyển khoản ngân hàng',
                  count: statistics.bankTransferCount,
                  amount: statistics.bankTransferRevenue,
                  total: totalConfirmed,
                  color: AppColors.primary,
                ),
                const Divider(height: 22),
                _methodRow(
                  icon: Icons.payments_outlined,
                  title: 'Tiền mặt',
                  count: statistics.cashCount,
                  amount: statistics.cashRevenue,
                  total: totalConfirmed,
                  color: AppColors.available,
                ),
              ],
            ),
    );
  }

  Widget _methodRow({
    required IconData icon,
    required String title,
    required int count,
    required int amount,
    required int total,
    required Color color,
  }) {
    final percent = total == 0 ? 0.0 : (amount / total) * 100;

    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$count giao dịch • ${percent.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Text(
          '${_formatCurrency(amount)} đ',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // ERROR & HELPERS
  // =====================================================

  Widget _buildError(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 46, color: Colors.red),
            const SizedBox(height: 12),
            const Text(
              'Không thể tải dữ liệu thống kê.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(
                AppErrorMessage.format(error),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _viewModel.refresh();
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    );
  }

  String _formatCurrency(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
  }

  String _formatShortCurrency(int value) {
    if (value == 0) return '0';
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}tr';
    }
    if (value >= 1000) {
      return '${(value / 1000).round()}k';
    }
    return value.toString();
  }
}
