import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/tenants/models/tenant_model.dart';
import 'package:roomease/features/owner/tenants/repositories/tenant_repository.dart';
import 'package:roomease/features/owner/tenants/viewmodels/tenant_view_model.dart';

class TenantDetailView extends StatefulWidget {
  final String tenantId;

  const TenantDetailView({super.key, required this.tenantId});

  @override
  State<TenantDetailView> createState() => _TenantDetailViewState();
}

class _TenantDetailViewState extends State<TenantDetailView> {
  late final TenantViewModel _viewModel;
  late Future<TenantModel?> _tenantFuture;

  bool _isRestoring = false;

  @override
  void initState() {
    super.initState();

    _viewModel = TenantViewModel();
    _loadTenant();
  }

  void _loadTenant() {
    _tenantFuture = _viewModel.getTenantById(widget.tenantId);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  // =====================================================
  // XÁC NHẬN KHÔI PHỤC
  // =====================================================

  Future<void> _confirmRestore(TenantModel tenant) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Khôi phục người thuê'),
          content: Text(
            'Bạn có chắc chắn muốn khôi phục hồ sơ của '
            '${tenant.fullName} không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.restore),
              label: const Text('Khôi phục'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await _restoreTenant();
  }

  // =====================================================
  // THỰC HIỆN KHÔI PHỤC
  // =====================================================

  Future<void> _restoreTenant() async {
    if (_isRestoring) return;

    setState(() {
      _isRestoring = true;
    });

    final messenger = ScaffoldMessenger.of(context);

    try {
      await _viewModel.activateTenant(widget.tenantId);

      if (!mounted) return;

      setState(_loadTenant);

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Đã khôi phục người thuê thành công.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(AppErrorMessage.format(error)),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRestoring = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết người thuê')),
      body: FutureBuilder<TenantModel?>(
        future: _tenantFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildError(AppErrorMessage.format(snapshot.error!));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final tenant = snapshot.data;

          if (tenant == null) {
            return const Center(
              child: Text('Không tìm thấy hồ sơ người thuê.'),
            );
          }

          return _buildContent(tenant);
        },
      ),
    );
  }

  Widget _buildContent(TenantModel tenant) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildProfileHeader(tenant),

        // Chỉ hiển thị nút khôi phục khi người thuê inactive.
        if (!tenant.isActive) ...[
          const SizedBox(height: 16),
          _buildRestoreButton(tenant),
        ],

        const SizedBox(height: 20),

        _buildSection(
          title: 'Thông tin cá nhân',
          icon: Icons.person_outline,
          children: [
            _buildInfo('Họ và tên', tenant.fullName),
            _buildInfo('Số điện thoại', tenant.phone),
            _buildInfo('Email', tenant.email),
            _buildInfo('Số CCCD', tenant.identityNumber),
            _buildInfo('Địa chỉ thường trú', tenant.address),
          ],
        ),

        const SizedBox(height: 16),

        _buildSection(
          title: 'Liên hệ khẩn cấp',
          icon: Icons.contact_emergency_outlined,
          children: [
            _buildInfo('Người liên hệ', tenant.emergencyContact),
            _buildInfo('Số điện thoại', tenant.emergencyPhone),
          ],
        ),

        const SizedBox(height: 16),

        _buildSection(
          title: 'Thông tin quản lý',
          icon: Icons.manage_accounts_outlined,
          children: [
            _buildInfo('Mã hồ sơ', tenant.id),
            _buildInfo('Mã nhà trọ', tenant.propertyId),
            _buildInfo('Mã phòng', tenant.roomId ?? 'Chưa được gán phòng'),
            _buildInfo(
              'Tài khoản',
              tenant.hasAccount ? 'Đã liên kết' : 'Chưa có tài khoản',
            ),
            if (tenant.hasAccount) _buildInfo('Firebase UID', tenant.userId!),
            _buildInfo(
              'Trạng thái',
              tenant.isActive ? 'Đang hoạt động' : 'Ngừng theo dõi',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _showLinkAccountDialog(tenant),
                icon: Icon(
                  tenant.hasAccount ? Icons.link : Icons.link_outlined,
                ),
                label: Text(
                  tenant.hasAccount
                      ? 'Cập nhật liên kết tài khoản'
                      : 'Liên kết tài khoản',
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        _buildSection(
          title: 'Thời gian',
          icon: Icons.schedule_outlined,
          children: [
            _buildInfo('Ngày tạo', _formatDate(tenant.createdAt)),
            _buildInfo('Cập nhật gần nhất', _formatDate(tenant.updatedAt)),
          ],
        ),
      ],
    );
  }

  // =====================================================
  // NÚT KHÔI PHỤC
  // =====================================================

  Widget _buildRestoreButton(TenantModel tenant) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Hồ sơ này đã ngừng theo dõi.',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Bạn có thể khôi phục hồ sơ để tiếp tục quản lý người thuê.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isRestoring ? null : () => _confirmRestore(tenant),
                icon: _isRestoring
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.restore),
                label: Text(
                  _isRestoring ? 'Đang khôi phục...' : 'Khôi phục người thuê',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(TenantModel tenant) {
    final color = tenant.isActive ? Colors.green : Colors.grey;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            CircleAvatar(
              radius: 38,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Text(
                tenant.fullName.isEmpty
                    ? '?'
                    : tenant.fullName[0].toUpperCase(),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              tenant.fullName,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(tenant.phone),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                tenant.isActive ? 'Đang hoạt động' : 'Ngừng theo dõi',
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(
            value.isEmpty ? 'Chưa cập nhật' : value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Future<void> _showLinkAccountDialog(TenantModel tenant) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => _LinkAccountDialog(tenant: tenant),
    );

    if (!mounted || result != true) return;
    setState(_loadTenant);
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Chưa có dữ liệu';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    return '$day/$month/$year';
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            const Text('Không thể tải thông tin người thuê'),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                setState(_loadTenant);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hộp thoại liên kết tài khoản Firebase với hồ sơ người thuê.
class _LinkAccountDialog extends StatefulWidget {
  final TenantModel tenant;

  const _LinkAccountDialog({required this.tenant});

  @override
  State<_LinkAccountDialog> createState() => _LinkAccountDialogState();
}

class _LinkAccountDialogState extends State<_LinkAccountDialog> {
  late final TextEditingController _uidController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _uidController = TextEditingController(text: widget.tenant.userId ?? '');
  }

  @override
  void dispose() {
    _uidController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      await TenantRepository().linkTenantAccount(
        tenantId: widget.tenant.id,
        userId: _uidController.text,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppErrorMessage.format(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Liên kết tài khoản người thuê'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nhập Firebase UID của tài khoản người thuê. UID có thể lấy từ Firebase Authentication.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _uidController,
            decoration: const InputDecoration(
              labelText: 'Firebase UID',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Liên kết'),
        ),
      ],
    );
  }
}
