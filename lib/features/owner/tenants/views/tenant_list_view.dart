import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/properties/repositories/property_repository.dart';

import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/owner/rooms/viewmodels/room_view_model.dart';

import 'package:roomease/features/owner/tenants/models/tenant_model.dart';
import 'package:roomease/features/owner/tenants/viewmodels/tenant_view_model.dart';
import 'package:roomease/features/owner/tenants/views/tenant_detail_view.dart';

class TenantListView extends StatefulWidget {
  const TenantListView({super.key});

  @override
  State<TenantListView> createState() => _TenantListViewState();
}

class _TenantListViewState extends State<TenantListView> {
  final PropertyRepository _propertyRepository = PropertyRepository();
  final TenantViewModel _tenantViewModel = TenantViewModel();
  final RoomViewModel _roomViewModel = RoomViewModel();

  final TextEditingController _searchController = TextEditingController();

  late final Stream<List<PropertyModel>> _propertiesStream;

  Stream<List<TenantModel>>? _tenantsStream;
  String? _streamPropertyId;

  String? _selectedPropertyId;
  String _searchQuery = '';
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();

    _propertiesStream = _propertyRepository.watchMyProperties();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (!mounted) return;

    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();

    _tenantViewModel.dispose();
    _roomViewModel.dispose();

    super.dispose();
  }

  Stream<List<TenantModel>> _getTenantsStream(String propertyId) {
    if (_tenantsStream == null || _streamPropertyId != propertyId) {
      _streamPropertyId = propertyId;
      _tenantsStream = _tenantViewModel.watchTenantsByProperty(propertyId);
    }

    return _tenantsStream!;
  }

  void _resetTenantsStream() {
    _tenantsStream = null;
    _streamPropertyId = null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý người thuê')),
      body: StreamBuilder<List<PropertyModel>>(
        stream: _propertiesStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildError(
              'Không thể tải nhà trọ: ${AppErrorMessage.format(snapshot.error!)}',
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final properties = snapshot.data ?? [];

          if (properties.isEmpty) {
            return _buildEmptyProperties();
          }

          final selectedExists = properties.any(
            (property) => property.id == _selectedPropertyId,
          );

          final selectedId = selectedExists
              ? _selectedPropertyId!
              : properties.first.id;

          final selectedProperty = properties.firstWhere(
            (property) => property.id == selectedId,
          );

          return _buildTenantList(selectedProperty, properties);
        },
      ),
    );
  }

  Widget _buildTenantList(
    PropertyModel property,
    List<PropertyModel> properties,
  ) {
    return StreamBuilder<List<TenantModel>>(
      key: ValueKey(property.id),
      stream: _getTenantsStream(property.id),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildError(
            'Không thể tải người thuê: ${AppErrorMessage.format(snapshot.error!)}',
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final tenants = snapshot.data ?? [];

        final filteredTenants = tenants.where((tenant) {
          final matchesSearch =
              tenant.fullName.toLowerCase().contains(_searchQuery) ||
              tenant.phone.toLowerCase().contains(_searchQuery) ||
              tenant.email.toLowerCase().contains(_searchQuery);

          final matchesStatus =
              _statusFilter == 'all' || tenant.status == _statusFilter;

          return matchesSearch && matchesStatus;
        }).toList();

        final activeCount = tenants
            .where((tenant) => tenant.status == 'active')
            .length;

        final inactiveCount = tenants
            .where((tenant) => tenant.status == 'inactive')
            .length;

        final accountCount = tenants
            .where((tenant) => tenant.hasAccount)
            .length;

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _resetTenantsStream();
            });
            await Future<void>.delayed(const Duration(milliseconds: 300));
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildPropertySelector(properties, property),

              const SizedBox(height: 20),

              _buildStatistics(
                total: tenants.length,
                active: activeCount,
                inactive: inactiveCount,
                accounts: accountCount,
              ),

              const SizedBox(height: 20),

              _buildSearchAndAdd(property),

              const SizedBox(height: 12),

              _buildFilter(),

              const SizedBox(height: 16),

              if (filteredTenants.isEmpty)
                _buildEmptyTenants()
              else
                ...filteredTenants.map(_buildTenantCard),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPropertySelector(
    List<PropertyModel> properties,
    PropertyModel selectedProperty,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nhà trọ đang quản lý',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedProperty.id,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.apartment),
                border: OutlineInputBorder(),
              ),
              items: properties.map((property) {
                return DropdownMenuItem<String>(
                  value: property.id,
                  child: Text(property.name, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null || value == _selectedPropertyId) {
                  return;
                }

                setState(() {
                  _selectedPropertyId = value;
                  _resetTenantsStream();
                });
              },
            ),
            const SizedBox(height: 8),
            Text(
              selectedProperty.address,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics({
    required int total,
    required int active,
    required int inactive,
    required int accounts,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tổng quan người thuê',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.8,
          children: [
            _buildStatCard(
              'Tổng người thuê',
              total,
              Icons.people_outline,
              Colors.blue,
            ),
            _buildStatCard(
              'Đang hoạt động',
              active,
              Icons.check_circle_outline,
              Colors.green,
            ),
            _buildStatCard(
              'Ngừng theo dõi',
              inactive,
              Icons.person_off_outlined,
              Colors.orange,
            ),
            _buildStatCard(
              'Đã có tài khoản',
              accounts,
              Icons.account_circle_outlined,
              Colors.purple,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, int value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(title, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndAdd(PropertyModel property) {
    return Column(
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Tìm theo tên, số điện thoại, email...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    onPressed: _searchController.clear,
                    icon: const Icon(Icons.clear),
                  )
                : null,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () {
              _showTenantDialog(property: property);
            },
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Thêm người thuê'),
          ),
        ),
      ],
    );
  }

  Widget _buildFilter() {
    return DropdownButtonFormField<String>(
      initialValue: _statusFilter,
      decoration: const InputDecoration(
        labelText: 'Lọc trạng thái',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.filter_list),
      ),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('Tất cả')),
        DropdownMenuItem(value: 'active', child: Text('Đang hoạt động')),
        DropdownMenuItem(value: 'inactive', child: Text('Ngừng theo dõi')),
      ],
      onChanged: (value) {
        if (value == null) return;
        setState(() {
          _statusFilter = value;
        });
      },
    );
  }

  Widget _buildTenantCard(TenantModel tenant) {
    final active = tenant.isActive;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TenantDetailView(tenantId: tenant.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primaryContainer,
                    child: Text(
                      tenant.fullName.isEmpty
                          ? '?'
                          : tenant.fullName[0].toUpperCase(),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tenant.fullName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(tenant.phone),
                        if (tenant.email.isNotEmpty)
                          Text(
                            tenant.email,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showTenantDialog(
                          property: PropertyModel(
                            id: tenant.propertyId,
                            ownerId: tenant.ownerId,
                            name: '',
                            address: '',
                            totalRooms: 0,
                            occupiedRooms: 0,
                            referenceRent: 0,
                          ),
                          existingTenant: tenant,
                        );
                      }

                      if (value == 'detail') {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                TenantDetailView(tenantId: tenant.id),
                          ),
                        );
                      }

                      if (value == 'deactivate') {
                        _confirmDeactivate(tenant);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'detail',
                        child: Text('Xem chi tiết'),
                      ),
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Chỉnh sửa'),
                      ),
                      if (tenant.isActive)
                        const PopupMenuItem(
                          value: 'deactivate',
                          child: Text('Ngừng theo dõi'),
                        ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  _buildStatusChip(
                    active ? 'Đang hoạt động' : 'Ngừng theo dõi',
                    active ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  _buildStatusChip(
                    tenant.hasAccount ? 'Đã có tài khoản' : 'Chưa có tài khoản',
                    tenant.hasAccount ? Colors.purple : Colors.blueGrey,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, Color color) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Future<void> _showTenantDialog({
    required PropertyModel property,
    TenantModel? existingTenant,
  }) async {
    final isEditing = existingTenant != null;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TenantFormDialog(
        property: property,
        existingTenant: existingTenant,
        tenantViewModel: _tenantViewModel,
        roomViewModel: _roomViewModel,
      ),
    );

    if (saved != true || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEditing
              ? 'Cập nhật người thuê thành công.'
              : 'Thêm người thuê thành công.',
        ),
      ),
    );
  }

  Future<void> _confirmDeactivate(TenantModel tenant) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ngừng theo dõi người thuê'),
          content: Text(
            'Bạn có chắc chắn muốn ngừng theo dõi ${tenant.fullName} không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    try {
      await _tenantViewModel.deactivateTenant(tenant.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã ngừng theo dõi người thuê.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppErrorMessage.format(error)),
        ),
      );
    }
  }

  Widget _buildEmptyProperties() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Bạn chưa có nhà trọ nào. Hãy tạo nhà trọ trước.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildEmptyTenants() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Icon(Icons.people_outline, size: 64),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty
                ? 'Chưa có người thuê nào'
                : 'Không tìm thấy người thuê phù hợp',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text('Nhấn Thêm người thuê để bắt đầu.'),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 52),
            const SizedBox(height: 12),
            const Text(
              'Đã xảy ra lỗi',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _resetTenantsStream();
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
}

/// Hộp thoại thêm hoặc chỉnh sửa người thuê, tự giải phóng các controller khi đóng xong.
class _TenantFormDialog extends StatefulWidget {
  final PropertyModel property;
  final TenantModel? existingTenant;
  final TenantViewModel tenantViewModel;
  final RoomViewModel roomViewModel;

  const _TenantFormDialog({
    required this.property,
    required this.existingTenant,
    required this.tenantViewModel,
    required this.roomViewModel,
  });

  @override
  State<_TenantFormDialog> createState() => _TenantFormDialogState();
}

class _TenantFormDialogState extends State<_TenantFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _identityController;
  late final TextEditingController _addressController;
  late final TextEditingController _emergencyController;
  late final TextEditingController _emergencyPhoneController;
  late final TextEditingController _uidController;
  late final Stream<List<RoomModel>> _roomsStream;

  String? _selectedRoomId;
  bool _isSaving = false;
  bool _isLookingUp = false;
  String? _errorMessage;
  String? _createdTenantId;

  bool get _isEditing => widget.existingTenant != null;

  String get _selectedPropertyId =>
      widget.existingTenant?.propertyId ?? widget.property.id;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTenant;

    _nameController = TextEditingController(text: existing?.fullName ?? '');
    _phoneController = TextEditingController(text: existing?.phone ?? '');
    _emailController = TextEditingController(text: existing?.email ?? '');
    _identityController = TextEditingController(
      text: existing?.identityNumber ?? '',
    );
    _addressController = TextEditingController(text: existing?.address ?? '');
    _emergencyController = TextEditingController(
      text: existing?.emergencyContact ?? '',
    );
    _emergencyPhoneController = TextEditingController(
      text: existing?.emergencyPhone ?? '',
    );
    _uidController = TextEditingController(text: existing?.userId ?? '');
    _selectedRoomId = existing?.roomId;
    _roomsStream = widget.roomViewModel.watchRooms(_selectedPropertyId);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _identityController.dispose();
    _addressController.dispose();
    _emergencyController.dispose();
    _emergencyPhoneController.dispose();
    _uidController.dispose();
    super.dispose();
  }

  Future<void> _lookupUserByUid() async {
    final uid = _uidController.text.trim();
    if (uid.isEmpty) {
      setState(() {
        _errorMessage = 'Vui lòng nhập UID.';
      });
      return;
    }

    setState(() {
      _isLookingUp = true;
      _errorMessage = null;
    });

    try {
      final data = await widget.tenantViewModel.findUserByUid(uid);
      if (!mounted) return;

      if (data == null) {
        setState(() {
          _isLookingUp = false;
          _errorMessage = 'Không tìm thấy người dùng với UID này.';
        });
        return;
      }

      final role = data['role'] as String?;
      if (role != 'tenant') {
        setState(() {
          _isLookingUp = false;
          _errorMessage = 'UID này không thuộc vai trò Người thuê.';
        });
        return;
      }

      setState(() {
        _nameController.text = (data['fullName'] as String? ?? '').trim();
        _phoneController.text = (data['phone'] as String? ?? '').trim();
        _emailController.text = (data['email'] as String? ?? '').trim();
        _isLookingUp = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLookingUp = false;
        _errorMessage = AppErrorMessage.format(error);
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Bạn cần đăng nhập lại.');
      }

      final existing = widget.existingTenant;
      final enteredUid = _uidController.text.trim();
      final tenantIdToEdit = existing?.id ?? _createdTenantId ?? '';
      final isUpdating = _isEditing || tenantIdToEdit.isNotEmpty;

      // Xác thực UID trước khi lưu mới để tránh tạo hồ sơ xong mới báo lỗi UID.
      if ((existing?.userId == null || existing!.userId!.isEmpty) &&
          enteredUid.isNotEmpty) {
        final targetUser = await widget.tenantViewModel.findUserByUid(
          enteredUid,
        );
        if (targetUser == null) {
          throw Exception('Không tìm thấy tài khoản với UID này.');
        }
        if (targetUser['role'] != 'tenant') {
          throw Exception('UID này không thuộc tài khoản Người thuê.');
        }
        if (targetUser['status'] != 'active') {
          throw Exception('Tài khoản người thuê này chưa được kích hoạt.');
        }
      }

      final tenant = TenantModel(
        id: tenantIdToEdit,
        ownerId: user.uid,
        propertyId: _selectedPropertyId,
        roomId: _selectedRoomId,
        userId: existing?.userId,
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        identityNumber: _identityController.text.trim(),
        address: _addressController.text.trim(),
        emergencyContact: _emergencyController.text.trim(),
        emergencyPhone: _emergencyPhoneController.text.trim(),
        status: existing?.status ?? 'active',
        createdAt: existing?.createdAt,
        updatedAt: existing?.updatedAt,
      );

      late final String savedTenantId;
      if (isUpdating) {
        await widget.tenantViewModel.updateTenant(tenant);
        savedTenantId = tenantIdToEdit;
      } else {
        savedTenantId = await widget.tenantViewModel.addTenant(tenant);
        _createdTenantId = savedTenantId;
      }

      if ((existing?.userId == null || existing!.userId!.isEmpty) &&
          enteredUid.isNotEmpty) {
        await widget.tenantViewModel.linkTenantAccount(
          tenantId: savedTenantId,
          userId: enteredUid,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppErrorMessage.format(error)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Text(_isEditing ? 'Chỉnh sửa người thuê' : 'Thêm người thuê'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _field(
                          _uidController,
                          'Firebase UID người thuê',
                          Icons.badge_outlined,
                          required: false,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _isLookingUp ? null : _lookupUserByUid,
                          icon: _isLookingUp
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.search, size: 18),
                          label: const Text(
                            'Tìm UID',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_errorMessage != null) ...[
                    Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _field(_nameController, 'Họ và tên', Icons.person_outline),
                  const SizedBox(height: 12),
                  _field(
                    _phoneController,
                    'Số điện thoại',
                    Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    _emailController,
                    'Email',
                    Icons.email_outlined,
                    required: false,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    _identityController,
                    'Số CCCD',
                    Icons.badge_outlined,
                    required: false,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    _addressController,
                    'Địa chỉ thường trú',
                    Icons.home_outlined,
                    required: false,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    _emergencyController,
                    'Người liên hệ khẩn cấp',
                    Icons.contact_emergency_outlined,
                    required: false,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    _emergencyPhoneController,
                    'Số điện thoại khẩn cấp',
                    Icons.phone_in_talk_outlined,
                    required: false,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<List<RoomModel>>(
                    stream: _roomsStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Text(
                          'Không thể tải phòng: ${AppErrorMessage.format(snapshot.error!)}',
                        );
                      }

                      if (!snapshot.hasData) {
                        return const LinearProgressIndicator();
                      }

                      final rooms = snapshot.data!
                          .where(
                            (room) =>
                                room.status == 'available' ||
                                room.id == _selectedRoomId,
                          )
                          .toList();

                      final validRoomIds = rooms.map((room) => room.id).toSet();

                      if (_selectedRoomId != null &&
                          !validRoomIds.contains(_selectedRoomId)) {
                        _selectedRoomId = null;
                      }

                      return DropdownButtonFormField<String?>(
                        initialValue: _selectedRoomId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Phòng (không bắt buộc)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.meeting_room_outlined),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Chưa chọn phòng'),
                          ),
                          ...rooms.map(
                            (room) => DropdownMenuItem<String?>(
                              value: room.id,
                              child: Text(
                                '${room.roomCode} - ${room.name}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedRoomId = value;
                          });
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isEditing ? 'Lưu thay đổi' : 'Thêm'),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool required = true,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';

        if (required && text.isEmpty) {
          return 'Vui lòng nhập $label.';
        }

        if (label == 'Email' && text.isNotEmpty) {
          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
            return 'Email không hợp lệ.';
          }
        }

        return null;
      },
    );
  }
}
