import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/invoices/viewmodels/invoice_view_model.dart';
import 'package:roomease/features/owner/invoices/views/invoice_form_view.dart';
import 'package:roomease/features/owner/invoices/views/invoice_detail_view.dart';

class InvoiceListView extends StatefulWidget {
  const InvoiceListView({super.key});

  @override
  State<InvoiceListView> createState() => _InvoiceListViewState();
}

class _InvoiceListViewState extends State<InvoiceListView> {
  late final InvoiceViewModel _viewModel;
  late final Stream<List<InvoiceModel>> _invoiceStream;

  final TextEditingController _searchController = TextEditingController();

  String _selectedStatus = 'all';

  @override
  void initState() {
    super.initState();

    _viewModel = InvoiceViewModel();
    _invoiceStream = _viewModel.watchMyInvoices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  // =====================================================
  // MỞ FORM TẠO HÓA ĐƠN
  // =====================================================

  Future<void> _openCreateInvoice() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const InvoiceFormView()),
    );
  }

  // =====================================================
  // MỞ CHI TIẾT HÓA ĐƠN
  // =====================================================

  Future<void> _openInvoiceDetail(InvoiceModel invoice) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InvoiceDetailView(invoiceId: invoice.id),
      ),
    );

    // Firestore Stream tự cập nhật danh sách sau khi quay lại.
  }

  // =====================================================
  // ĐỊNH DẠNG TIỀN
  // =====================================================

  String _formatCurrency(int amount) {
    final value = amount.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < value.length; i++) {
      buffer.write(value[i]);

      final remaining = value.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return '${buffer.toString()} đ';
  }

  // =====================================================
  // LỌC HÓA ĐƠN
  // =====================================================

  List<InvoiceModel> _filterInvoices(List<InvoiceModel> invoices) {
    final keyword = _searchController.text.trim().toLowerCase();

    return invoices.where((invoice) {
      final matchesSearch =
          invoice.invoiceCode.toLowerCase().contains(keyword) ||
          invoice.propertyName.toLowerCase().contains(keyword) ||
          invoice.roomName.toLowerCase().contains(keyword) ||
          invoice.tenantNames.any(
            (name) => name.toLowerCase().contains(keyword),
          );

      final status = invoice.displayStatus;

      final matchesStatus = switch (_selectedStatus) {
        'unpaid' => status == InvoiceStatus.unpaid,
        'partial' => status == InvoiceStatus.partial,
        'paid' => status == InvoiceStatus.paid,
        'overdue' => status == InvoiceStatus.overdue,
        'cancelled' => status == InvoiceStatus.cancelled,
        _ => true,
      };

      return matchesSearch && matchesStatus;
    }).toList();
  }

  // =====================================================
  // THỐNG KÊ
  // =====================================================

  int _countByStatus(List<InvoiceModel> invoices, InvoiceStatus status) {
    return invoices.where((invoice) => invoice.displayStatus == status).length;
  }

  int _countUnpaid(List<InvoiceModel> invoices) {
    return invoices.where((invoice) {
      final status = invoice.displayStatus;

      return status == InvoiceStatus.unpaid || status == InvoiceStatus.partial;
    }).length;
  }

  // =====================================================
  // GIAO DIỆN CHÍNH
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        title: const Text(
          'Quản lý hóa đơn',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF173F35),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Tạo hóa đơn',
            onPressed: _openCreateInvoice,
            icon: const Icon(Icons.add_circle_outline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<InvoiceModel>>(
        stream: _invoiceStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildError(AppErrorMessage.format(snapshot.error!));
          }

          final invoices = snapshot.data ?? [];

          return _buildContent(invoices);
        },
      ),
    );
  }

  // =====================================================
  // NỘI DUNG
  // =====================================================

  Widget _buildContent(List<InvoiceModel> invoices) {
    final filteredInvoices = _filterInvoices(invoices);

    final totalAmount = invoices
        .where((invoice) => !invoice.isCancelled)
        .fold<int>(0, (total, invoice) => total + invoice.totalAmount);

    final remainingAmount = invoices
        .where((invoice) => !invoice.isCancelled)
        .fold<int>(0, (total, invoice) => total + invoice.remainingAmount);

    return RefreshIndicator(
      onRefresh: () async {
        await Future.delayed(const Duration(milliseconds: 300));
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSummary(
            totalInvoices: invoices.length,
            paidInvoices: _countByStatus(invoices, InvoiceStatus.paid),
            unpaidInvoices: _countUnpaid(invoices),
            overdueInvoices: _countByStatus(invoices, InvoiceStatus.overdue),
            totalAmount: totalAmount,
            remainingAmount: remainingAmount,
          ),

          const SizedBox(height: 24),

          _buildSectionTitle('Danh sách hóa đơn'),

          const SizedBox(height: 12),

          _buildSearchField(),

          const SizedBox(height: 12),

          _buildStatusFilter(),

          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kết quả (${filteredInvoices.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Text(
                '${invoices.length} hóa đơn',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (filteredInvoices.isEmpty)
            _buildEmptyState()
          else
            ...filteredInvoices.map(_buildInvoiceCard),
        ],
      ),
    );
  }

  // =====================================================
  // THỐNG KÊ
  // =====================================================

  Widget _buildSummary({
    required int totalInvoices,
    required int paidInvoices,
    required int unpaidInvoices,
    required int overdueInvoices,
    required int totalAmount,
    required int remainingAmount,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.65,
          children: [
            _buildStatCard(
              title: 'Tổng hóa đơn',
              value: totalInvoices.toString(),
              icon: Icons.receipt_long_outlined,
              color: const Color(0xFF2878C8),
            ),
            _buildStatCard(
              title: 'Đã thanh toán',
              value: paidInvoices.toString(),
              icon: Icons.check_circle_outline,
              color: const Color(0xFF28A879),
            ),
            _buildStatCard(
              title: 'Chưa thanh toán',
              value: unpaidInvoices.toString(),
              icon: Icons.access_time,
              color: const Color(0xFFE69A27),
            ),
            _buildStatCard(
              title: 'Quá hạn',
              value: overdueInvoices.toString(),
              icon: Icons.warning_amber_outlined,
              color: const Color(0xFFD94B4B),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF173F35),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tổng quan công nợ',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                _formatCurrency(remainingAmount),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(color: Colors.white24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tổng giá trị hóa đơn',
                    style: TextStyle(color: Colors.white70),
                  ),
                  Flexible(
                    child: Text(
                      _formatCurrency(totalAmount),
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 23),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF173F35),
            ),
          ),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // TIÊU ĐỀ
  // =====================================================

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF173F35),
      ),
    );
  }

  // =====================================================
  // TÌM KIẾM
  // =====================================================

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Tìm mã hóa đơn, phòng, người thuê...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
      ),
    );
  }

  // =====================================================
  // BỘ LỌC TRẠNG THÁI
  // =====================================================

  Widget _buildStatusFilter() {
    final filters = [
      ('all', 'Tất cả'),
      ('unpaid', 'Chưa trả'),
      ('partial', 'Trả một phần'),
      ('paid', 'Đã trả'),
      ('overdue', 'Quá hạn'),
      ('cancelled', 'Đã hủy'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedStatus == filter.$1;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter.$2),
              selected: isSelected,
              onSelected: (_) {
                setState(() {
                  _selectedStatus = filter.$1;
                });
              },
              selectedColor: const Color(0xFFDCECE5),
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected
                    ? const Color(0xFF173F35)
                    : Colors.grey.shade700,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              side: BorderSide(
                color: isSelected
                    ? const Color(0xFF28A879)
                    : Colors.grey.shade200,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // =====================================================
  // THẺ HÓA ĐƠN - ĐÃ TÍCH HỢP CHI TIẾT
  // =====================================================

  Widget _buildInvoiceCard(InvoiceModel invoice) {
    final status = invoice.displayStatus;
    final statusInfo = _getStatusInfo(status);

    return InkWell(
      onTap: () => _openInvoiceDetail(invoice),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    invoice.invoiceCode,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF173F35),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusInfo.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusInfo.label,
                    style: TextStyle(
                      color: statusInfo.color,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _buildInfoRow(Icons.home_outlined, invoice.propertyName),

            const SizedBox(height: 6),

            _buildInfoRow(Icons.meeting_room_outlined, invoice.roomName),

            const SizedBox(height: 6),

            _buildInfoRow(
              Icons.people_outline,
              invoice.tenantNames.isEmpty
                  ? 'Chưa có thông tin người thuê'
                  : invoice.tenantNames.join(', '),
            ),

            const SizedBox(height: 6),

            _buildInfoRow(
              Icons.calendar_month_outlined,
              'Kỳ hóa đơn: ${invoice.billingMonth}/${invoice.billingYear}',
            ),

            const Divider(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tổng tiền',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                Text(
                  _formatCurrency(invoice.totalAmount),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF173F35),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Đã thanh toán',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                Text(
                  _formatCurrency(invoice.paidAmount),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF28A879),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Còn phải trả',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                Text(
                  _formatCurrency(invoice.remainingAmount),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: invoice.remainingAmount > 0
                        ? const Color(0xFFD94B4B)
                        : const Color(0xFF28A879),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Text(
              'Hạn thanh toán: ${_formatDate(invoice.dueDate)}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),

            const SizedBox(height: 12),

            const Divider(height: 1),

            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  'Xem chi tiết',
                  style: TextStyle(
                    color: Color(0xFF173F35),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 13,
                  color: Colors.grey.shade600,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade500),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // TRẠNG THÁI HÓA ĐƠN
  // =====================================================

  ({String label, Color color}) _getStatusInfo(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.unpaid:
        return (label: 'Chưa thanh toán', color: const Color(0xFFE69A27));

      case InvoiceStatus.partial:
        return (label: 'Thanh toán một phần', color: const Color(0xFF2878C8));

      case InvoiceStatus.paid:
        return (label: 'Đã thanh toán', color: const Color(0xFF28A879));

      case InvoiceStatus.overdue:
        return (label: 'Quá hạn', color: const Color(0xFFD94B4B));

      case InvoiceStatus.cancelled:
        return (label: 'Đã hủy', color: Colors.grey);
    }
  }

  // =====================================================
  // TRỐNG DỮ LIỆU
  // =====================================================

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 52,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          const Text(
            'Không tìm thấy hóa đơn',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          const SizedBox(height: 6),
          Text(
            'Hóa đơn sẽ xuất hiện tại đây khi được tạo.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _openCreateInvoice,
            icon: const Icon(Icons.add),
            label: const Text('Tạo hóa đơn'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF173F35),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // LỖI
  // =====================================================

  Widget _buildError(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            const Text(
              'Không thể tải danh sách hóa đơn',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // ĐỊNH DẠNG NGÀY
  // =====================================================

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }
}
