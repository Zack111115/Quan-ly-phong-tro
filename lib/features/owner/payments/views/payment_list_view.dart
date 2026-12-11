import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/payments/viewmodels/payment_view_model.dart';
import 'package:roomease/features/owner/payments/views/payment_detail_view.dart';
import 'package:roomease/features/owner/payments/views/reject_payment_dialog.dart';

class PaymentListView extends StatefulWidget {
  const PaymentListView({super.key});

  @override
  State<PaymentListView> createState() => _PaymentListViewState();
}

class _PaymentListViewState extends State<PaymentListView> {
  late final PaymentViewModel _viewModel;
  late final Stream<List<PaymentModel>> _paymentStream;

  final TextEditingController _searchController = TextEditingController();

  String _selectedStatus = 'all';
  String _searchText = '';

  @override
  void initState() {
    super.initState();

    _viewModel = PaymentViewModel();
    _paymentStream = _viewModel.watchMyPayments();

    _searchController.addListener(() {
      if (!mounted) return;

      setState(() {
        _searchText = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();

    super.dispose();
  }

  // =====================================================
  // ĐỊNH DẠNG TIỀN
  // =====================================================

  String _formatMoney(int amount) {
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
  // ĐỊNH DẠNG NGÀY
  // =====================================================

  String _formatDate(DateTime? date) {
    if (date == null) return 'Đang cập nhật';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    return '$day/$month/$year';
  }

  // =====================================================
  // MỞ CHI TIẾT GIAO DỊCH
  // =====================================================

  Future<void> _openPaymentDetail(PaymentModel payment) async {
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentDetailView(paymentId: payment.id),
      ),
    );
  }

  // =====================================================
  // LỌC GIAO DỊCH
  // =====================================================

  List<PaymentModel> _filterPayments(List<PaymentModel> payments) {
    return payments.where((payment) {
      final keyword = _searchText;

      final matchesSearch =
          keyword.isEmpty ||
          payment.invoiceCode.toLowerCase().contains(keyword) ||
          payment.propertyName.toLowerCase().contains(keyword) ||
          payment.roomName.toLowerCase().contains(keyword) ||
          payment.tenantNames.any(
            (name) => name.toLowerCase().contains(keyword),
          ) ||
          payment.transactionCode.toLowerCase().contains(keyword);

      final matchesStatus =
          _selectedStatus == 'all' || payment.status.value == _selectedStatus;

      return matchesSearch && matchesStatus;
    }).toList();
  }

  // =====================================================
  // THỐNG KÊ
  // =====================================================

  int _countByStatus(List<PaymentModel> payments, PaymentStatus status) {
    return payments.where((payment) {
      return payment.status == status;
    }).length;
  }

  int _totalConfirmed(List<PaymentModel> payments) {
    return payments
        .where((payment) => payment.isConfirmed)
        .fold<int>(0, (total, payment) => total + payment.amount);
  }

  // =====================================================
  // XÁC NHẬN THANH TOÁN
  // =====================================================

  Future<void> _confirmPayment(PaymentModel payment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xác nhận thanh toán'),
          content: Text(
            'Bạn có chắc chắn muốn xác nhận giao dịch '
            '${payment.invoiceCode} với số tiền '
            '${_formatMoney(payment.amount)} không?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final success = await _viewModel.confirmPayment(payment.id);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? _viewModel.successMessage ?? 'Xác nhận thanh toán thành công.'
              : _viewModel.errorMessage ?? 'Không thể xác nhận thanh toán.',
        ),
      ),
    );
  }

  // =====================================================
  // TỪ CHỐI THANH TOÁN
  // =====================================================

  Future<void> _rejectPayment(PaymentModel payment) async {
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => const RejectPaymentDialog(
        description: 'Bạn có thể nhập lý do từ chối giao dịch.',
      ),
    );

    if (result == null || !mounted) return;

    final success = await _viewModel.rejectPayment(
      paymentId: payment.id,
      reason: result,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? _viewModel.successMessage ?? 'Đã từ chối giao dịch.'
              : _viewModel.errorMessage ?? 'Không thể từ chối giao dịch.',
        ),
      ),
    );
  }

  // =====================================================
  // GIAO DIỆN
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        title: const Text(
          'Quản lý thanh toán',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF173F35),
        elevation: 0,
      ),
      body: StreamBuilder<List<PaymentModel>>(
        stream: _paymentStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildError(AppErrorMessage.format(snapshot.error!));
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final payments = snapshot.data ?? [];
          final filteredPayments = _filterPayments(payments);

          return RefreshIndicator(
            onRefresh: () async {
              await Future.delayed(const Duration(milliseconds: 300));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSummary(payments),
                const SizedBox(height: 20),
                _buildSearch(),
                const SizedBox(height: 16),
                _buildStatusFilters(),
                const SizedBox(height: 16),
                _buildPaymentHeader(filteredPayments.length),
                const SizedBox(height: 12),

                if (filteredPayments.isEmpty)
                  _buildEmpty()
                else
                  ...filteredPayments.map(
                    (payment) => _buildPaymentCard(payment),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // =====================================================
  // THỐNG KÊ TỔNG QUAN
  // =====================================================

  Widget _buildSummary(List<PaymentModel> payments) {
    final total = payments.length;

    final pending = _countByStatus(payments, PaymentStatus.pending);

    final confirmed = _countByStatus(payments, PaymentStatus.confirmed);

    final rejected = _countByStatus(payments, PaymentStatus.rejected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tổng quan giao dịch',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF173F35),
          ),
        ),
        const SizedBox(height: 12),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.65,
          children: [
            _buildStatCard(
              title: 'Tổng giao dịch',
              value: total.toString(),
              icon: Icons.receipt_long_outlined,
              color: const Color(0xFF2878C8),
            ),
            _buildStatCard(
              title: 'Chờ xác nhận',
              value: pending.toString(),
              icon: Icons.pending_actions,
              color: Colors.orange,
            ),
            _buildStatCard(
              title: 'Đã xác nhận',
              value: confirmed.toString(),
              icon: Icons.check_circle_outline,
              color: const Color(0xFF28A879),
            ),
            _buildStatCard(
              title: 'Bị từ chối',
              value: rejected.toString(),
              icon: Icons.cancel_outlined,
              color: Colors.red,
            ),
          ],
        ),

        const SizedBox(height: 12),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF173F35),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tổng tiền đã xác nhận',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Text(
                _formatMoney(_totalConfirmed(payments)),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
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
        border: Border.all(color: const Color(0xFFE8EEEA)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // TÌM KIẾM
  // =====================================================

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Tìm mã hóa đơn, phòng, người thuê...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchText.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _searchController.clear();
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
      ),
    );
  }

  // =====================================================
  // LỌC TRẠNG THÁI
  // =====================================================

  Widget _buildStatusFilters() {
    final filters = [
      ('all', 'Tất cả'),
      ('pending', 'Chờ xác nhận'),
      ('confirmed', 'Đã xác nhận'),
      ('rejected', 'Bị từ chối'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = _selectedStatus == filter.$1;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter.$2),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  _selectedStatus = filter.$1;
                });
              },
              selectedColor: const Color(0xFFD9EDE4),
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: selected ? const Color(0xFF173F35) : Colors.black87,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
              side: BorderSide(
                color: selected
                    ? const Color(0xFF28A879)
                    : const Color(0xFFE0E7E2),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // =====================================================
  // TIÊU ĐỀ DANH SÁCH
  // =====================================================

  Widget _buildPaymentHeader(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Danh sách giao dịch',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF173F35),
          ),
        ),
        Text(
          '$count giao dịch',
          style: const TextStyle(color: Colors.black54, fontSize: 13),
        ),
      ],
    );
  }

  // =====================================================
  // THẺ GIAO DỊCH
  // =====================================================

  Widget _buildPaymentCard(PaymentModel payment) {
    final isPending = payment.isPending;

    return InkWell(
      onTap: () => _openPaymentDetail(payment),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8EEEA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    payment.invoiceCode,
                    style: const TextStyle(
                      color: Color(0xFF173F35),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                _buildStatusBadge(payment),
              ],
            ),

            const SizedBox(height: 12),

            _buildInfoRow(Icons.apartment_outlined, payment.propertyName),

            const SizedBox(height: 7),

            _buildInfoRow(Icons.meeting_room_outlined, payment.roomName),

            const SizedBox(height: 7),

            _buildInfoRow(
              Icons.people_outline,
              payment.tenantNames.isEmpty
                  ? 'Chưa có thông tin người thuê'
                  : payment.tenantNames.join(', '),
            ),

            const Divider(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Số tiền', style: TextStyle(color: Colors.black54)),
                Text(
                  _formatMoney(payment.amount),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF173F35),
                    fontSize: 17,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Icon(
                  payment.isCash
                      ? Icons.payments_outlined
                      : Icons.account_balance_outlined,
                  size: 17,
                  color: Colors.black54,
                ),
                const SizedBox(width: 7),
                Text(
                  payment.displayMethod,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const Spacer(),
                Text(
                  _formatDate(payment.createdAt),
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),

            if (payment.transactionCode.isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildInfoRow(
                Icons.tag,
                'Mã giao dịch: ${payment.transactionCode}',
              ),
            ],

            if (payment.note.isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildInfoRow(Icons.notes, payment.note),
            ],

            const SizedBox(height: 14),

            // NÚT XEM CHI TIẾT
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _openPaymentDetail(payment),
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('Chi tiết'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF173F35),
                ),
              ),
            ),

            // NÚT XÁC NHẬN VÀ TỪ CHỐI
            if (isPending) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _viewModel.isSaving
                          ? null
                          : () => _rejectPayment(payment),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Từ chối'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _viewModel.isSaving
                          ? null
                          : () => _confirmPayment(payment),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Xác nhận'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF173F35),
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
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: Colors.black54),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  // =====================================================
  // TRẠNG THÁI GIAO DỊCH
  // =====================================================

  Widget _buildStatusBadge(PaymentModel payment) {
    Color color;
    Color background;

    switch (payment.status) {
      case PaymentStatus.pending:
        color = Colors.orange.shade800;
        background = Colors.orange.shade50;
        break;

      case PaymentStatus.confirmed:
        color = Colors.green.shade800;
        background = Colors.green.shade50;
        break;

      case PaymentStatus.rejected:
        color = Colors.red.shade800;
        background = Colors.red.shade50;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        payment.displayStatus,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // =====================================================
  // TRỐNG DỮ LIỆU
  // =====================================================

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 20),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 55,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 14),
          const Text(
            'Không tìm thấy giao dịch',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 6),
          const Text(
            'Thử thay đổi từ khóa tìm kiếm hoặc bộ lọc.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // LỖI STREAM
  // =====================================================

  Widget _buildError(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Không thể tải danh sách giao dịch',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
