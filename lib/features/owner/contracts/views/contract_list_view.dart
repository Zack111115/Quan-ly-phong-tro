import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';

import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/contracts/viewmodels/contract_view_model.dart';
import 'package:roomease/features/owner/contracts/views/contract_detail_view.dart';

import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/properties/repositories/property_repository.dart';

import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/owner/rooms/repositories/room_repository.dart';

import 'package:roomease/features/owner/tenants/models/tenant_model.dart';
import 'package:roomease/features/owner/tenants/repositories/tenant_repository.dart';

class ContractListView extends StatefulWidget {
  const ContractListView({super.key});

  @override
  State<ContractListView> createState() => _ContractListViewState();
}

class _ContractListViewState extends State<ContractListView> {
  late final ContractViewModel _viewModel;

  final TextEditingController _searchController = TextEditingController();

  final PropertyRepository _propertyRepository = PropertyRepository();

  final RoomRepository _roomRepository = RoomRepository();

  final TenantRepository _tenantRepository = TenantRepository();

  @override
  void initState() {
    super.initState();
    _viewModel = ContractViewModel();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _formatMoney(int amount) {
    return NumberFormat('#,###', 'vi_VN').format(amount);
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  String _statusText(ContractStatus status) {
    switch (status) {
      case ContractStatus.active:
        return 'Đang hiệu lực';
      case ContractStatus.expiring:
        return 'Sắp hết hạn';
      case ContractStatus.expired:
        return 'Đã hết hạn';
      case ContractStatus.terminated:
        return 'Đã chấm dứt';
    }
  }

  Color _statusColor(ContractStatus status) {
    switch (status) {
      case ContractStatus.active:
        return AppColors.available;
      case ContractStatus.expiring:
        return AppColors.pending;
      case ContractStatus.expired:
        return AppColors.overdue;
      case ContractStatus.terminated:
        return AppColors.inactive;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Quản lý hợp đồng',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.surface,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddContractDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Thêm hợp đồng'),
      ),
      body: StreamBuilder<List<ContractModel>>(
        stream: _viewModel.watchMyContracts(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState(
              AppErrorMessage.format(snapshot.error!),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allContracts = snapshot.data ?? [];

          return AnimatedBuilder(
            animation: _viewModel,
            builder: (context, child) {
              final filteredContracts = _viewModel.filterContracts(
                allContracts,
              );

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIntroduction(),
                    const SizedBox(height: 20),
                    _buildStatistics(allContracts),
                    const SizedBox(height: 24),
                    _buildSearchField(),
                    const SizedBox(height: 16),
                    _buildFilters(),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Danh sách hợp đồng',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${filteredContracts.length} hợp đồng',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (filteredContracts.isEmpty)
                      _buildEmptyState()
                    else
                      ...filteredContracts.map(_buildContractCard),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.overdue),
            const SizedBox(height: 12),
            const Text(
              'Không thể tải danh sách hợp đồng',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroduction() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hợp đồng thuê phòng',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Theo dõi thời hạn và thông tin thuê phòng của khách hàng.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildStatistics(List<ContractModel> contracts) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.8,
      children: [
        _buildStatisticCard(
          title: 'Tổng hợp đồng',
          value: _viewModel.totalContracts(contracts),
          icon: Icons.description_outlined,
          color: AppColors.primary,
        ),
        _buildStatisticCard(
          title: 'Đang hiệu lực',
          value: _viewModel.activeContracts(contracts),
          icon: Icons.check_circle_outline,
          color: AppColors.available,
        ),
        _buildStatisticCard(
          title: 'Sắp hết hạn',
          value: _viewModel.expiringContracts(contracts),
          icon: Icons.schedule,
          color: AppColors.pending,
        ),
        _buildStatisticCard(
          title: 'Đã hết hạn',
          value: _viewModel.expiredContracts(contracts),
          icon: Icons.event_busy_outlined,
          color: AppColors.overdue,
        ),
      ],
    );
  }

  Widget _buildStatisticCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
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
          Row(
            children: [
              Icon(icon, color: color, size: 19),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: _viewModel.search,
      decoration: InputDecoration(
        hintText: 'Tìm mã hợp đồng, phòng, người thuê...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  _searchController.clear();
                  _viewModel.search('');
                },
                icon: const Icon(Icons.close),
              ),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    final filters = <({String label, ContractStatus? status})>[
      (label: 'Tất cả', status: null),
      (label: 'Đang hiệu lực', status: ContractStatus.active),
      (label: 'Sắp hết hạn', status: ContractStatus.expiring),
      (label: 'Đã hết hạn', status: ContractStatus.expired),
      (label: 'Đã chấm dứt', status: ContractStatus.terminated),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = _viewModel.selectedStatus == filter.status;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter.label),
              selected: selected,
              onSelected: (_) {
                _viewModel.filterByStatus(filter.status);
              },
              selectedColor: AppColors.primary.withValues(alpha: 0.12),
              labelStyle: TextStyle(
                color: selected ? AppColors.primary : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
              side: BorderSide(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildContractCard(ContractModel contract) {
    final status = contract.displayStatus;
    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openContractDetail(contract),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.description_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          contract.contractCode,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${contract.propertyName} • '
                          'Phòng ${contract.roomName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(color: AppColors.border, height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 17,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      contract.tenantNames.join(', '),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    size: 17,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_formatDate(contract.startDate)} - '
                      '${_formatDate(contract.endDate)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Giá thuê mỗi tháng',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_formatMoney(contract.monthlyRent)} đ',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      _statusText(status),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off, size: 48, color: AppColors.textSecondary),
          SizedBox(height: 12),
          Text(
            'Không tìm thấy hợp đồng',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Thử thay đổi từ khóa hoặc bộ lọc.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  void _openContractDetail(ContractModel contract) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContractDetailView(
          contract: contract,
          onTerminate: () async {
            final success = await _viewModel.terminateContract(contract.id);

            if (!success) {
              throw Exception(
                _viewModel.errorMessage ?? 'Không thể chấm dứt hợp đồng.',
              );
            }
          },
        ),
      ),
    );
  }

  // =====================================================
  // FORM TẠO HỢP ĐỒNG
  // =====================================================

  Future<void> _showAddContractDialog() async {
    final messenger = ScaffoldMessenger.of(context);

    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ContractFormDialog(
        viewModel: _viewModel,
        propertyRepository: _propertyRepository,
        roomRepository: _roomRepository,
        tenantRepository: _tenantRepository,
        messenger: messenger,
        formatDate: _formatDate,
      ),
    );

    if (created != true || !mounted) return;

    messenger.showSnackBar(
      const SnackBar(content: Text('Tạo hợp đồng thành công.')),
    );
  }
}

/// Hộp thoại tạo hợp đồng mới, tự giải phóng các controller khi đóng xong.
class _ContractFormDialog extends StatefulWidget {
  final ContractViewModel viewModel;
  final PropertyRepository propertyRepository;
  final RoomRepository roomRepository;
  final TenantRepository tenantRepository;
  final ScaffoldMessengerState messenger;
  final String Function(DateTime date) formatDate;

  const _ContractFormDialog({
    required this.viewModel,
    required this.propertyRepository,
    required this.roomRepository,
    required this.tenantRepository,
    required this.messenger,
    required this.formatDate,
  });

  @override
  State<_ContractFormDialog> createState() => _ContractFormDialogState();
}

class _ContractFormDialogState extends State<_ContractFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _rentController;
  late final TextEditingController _depositController;
  late final TextEditingController _paymentDayController;
  late final TextEditingController _noteController;

  late final Stream<List<PropertyModel>> _propertiesStream;
  Stream<List<RoomModel>>? _roomsStream;
  Stream<List<TenantModel>>? _tenantsStream;
  String? _loadedPropertyId;

  String? _selectedPropertyId;
  String? _selectedRoomId;
  final Set<String> _selectedTenantIds = <String>{};

  late DateTime _startDate;
  late DateTime _endDate;
  String? _dateError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _rentController = TextEditingController();
    _depositController = TextEditingController();
    _paymentDayController = TextEditingController(text: '5');
    _noteController = TextEditingController();

    _propertiesStream = widget.propertyRepository.watchMyProperties();
    _startDate = DateTime.now();
    _endDate = DateTime(_startDate.year + 1, _startDate.month, _startDate.day);
  }

  @override
  void dispose() {
    _rentController.dispose();
    _depositController.dispose();
    _paymentDayController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _syncPropertyStreams(String propertyId) {
    if (_loadedPropertyId == propertyId) return;
    _loadedPropertyId = propertyId;
    _roomsStream = widget.roomRepository.watchRooms(propertyId);
    _tenantsStream = widget.tenantRepository.watchTenantsByProperty(propertyId);
  }

  Future<void> _submit() async {
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_selectedPropertyId == null || _selectedRoomId == null) {
      widget.messenger.showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn nhà trọ và phòng trống.')),
      );
      return;
    }

    if (_selectedTenantIds.isEmpty) {
      widget.messenger.showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất một người thuê.')),
      );
      return;
    }

    final rent = int.tryParse(_rentController.text.trim());
    final deposit = int.tryParse(_depositController.text.trim());
    final paymentDay = int.tryParse(_paymentDayController.text.trim());

    if (rent == null || rent <= 0) {
      widget.messenger.showSnackBar(
        const SnackBar(content: Text('Giá thuê phải lớn hơn 0.')),
      );
      return;
    }

    if (deposit == null || deposit < 0) {
      widget.messenger.showSnackBar(
        const SnackBar(content: Text('Tiền đặt cọc không hợp lệ.')),
      );
      return;
    }

    if (paymentDay == null || paymentDay < 1 || paymentDay > 28) {
      widget.messenger.showSnackBar(
        const SnackBar(content: Text('Ngày thanh toán phải từ 1 đến 28.')),
      );
      return;
    }

    if (!_endDate.isAfter(_startDate)) {
      setState(() {
        _dateError = 'Ngày kết thúc phải sau ngày bắt đầu.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final contract = ContractModel(
      id: '',
      ownerId: '',
      propertyId: _selectedPropertyId!,
      roomId: _selectedRoomId!,
      tenantIds: _selectedTenantIds.toList(),
      contractCode: 'HD${DateTime.now().millisecondsSinceEpoch}',
      propertyName: '',
      roomName: '',
      tenantNames: const [],
      startDate: _startDate,
      endDate: _endDate,
      monthlyRent: rent,
      deposit: deposit,
      paymentDay: paymentDay,
      note: _noteController.text.trim(),
      status: ContractStatus.active,
    );

    final result = await widget.viewModel.addContract(contract);

    if (!mounted) return;

    if (result == null) {
      setState(() {
        _isSubmitting = false;
      });

      widget.messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.viewModel.errorMessage ?? 'Không thể tạo hợp đồng.',
          ),
        ),
      );
      return;
    }

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedPropertyId != null) {
      _syncPropertyStreams(_selectedPropertyId!);
    }

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: const Text('Thêm hợp đồng mới'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '1. Chọn nhà trọ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  StreamBuilder<List<PropertyModel>>(
                    stream: _propertiesStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _buildStreamError('Không thể tải nhà trọ.');
                      }

                      if (!snapshot.hasData) {
                        return const LinearProgressIndicator();
                      }

                      final properties = snapshot.data!;

                      if (properties.isEmpty) {
                        return _buildFormNotice(
                          'Bạn chưa có nhà trọ. Hãy tạo nhà trọ trước.',
                        );
                      }

                      final propertyExists = properties.any(
                        (item) => item.id == _selectedPropertyId,
                      );

                      if (!propertyExists) {
                        _selectedPropertyId = null;
                        _selectedRoomId = null;
                        _selectedTenantIds.clear();
                      }

                      return DropdownButtonFormField<String>(
                        key: ValueKey('prop_${_selectedPropertyId ?? ''}'),
                        initialValue: _selectedPropertyId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Nhà trọ',
                          border: OutlineInputBorder(),
                        ),
                        items: properties.map((property) {
                          return DropdownMenuItem<String>(
                            value: property.id,
                            child: Text(
                              property.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Vui lòng chọn nhà trọ.';
                          }
                          return null;
                        },
                        onChanged: (value) {
                          setState(() {
                            _selectedPropertyId = value;
                            _selectedRoomId = null;
                            _selectedTenantIds.clear();
                            if (value != null) {
                              _syncPropertyStreams(value);
                            }
                          });
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 20),
                  const Text(
                    '2. Chọn phòng trống',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  if (_selectedPropertyId == null)
                    _buildFormNotice('Vui lòng chọn nhà trọ trước.')
                  else
                    StreamBuilder<List<RoomModel>>(
                      stream: _roomsStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return _buildStreamError(
                            'Không thể tải danh sách phòng.',
                          );
                        }

                        if (!snapshot.hasData) {
                          return const LinearProgressIndicator();
                        }

                        final availableRooms = snapshot.data!
                            .where((room) => room.status == 'available')
                            .toList();

                        final roomExists = availableRooms.any(
                          (room) => room.id == _selectedRoomId,
                        );

                        if (!roomExists) {
                          _selectedRoomId = null;
                        }

                        if (availableRooms.isEmpty) {
                          return _buildFormNotice(
                            'Nhà trọ này hiện không có phòng trống.',
                          );
                        }

                        return DropdownButtonFormField<String>(
                          key: ValueKey(
                            'room_${_selectedPropertyId ?? ''}_${_selectedRoomId ?? ''}',
                          ),
                          initialValue: _selectedRoomId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Phòng',
                            border: OutlineInputBorder(),
                          ),
                          items: availableRooms.map((room) {
                            return DropdownMenuItem<String>(
                              value: room.id,
                              child: Text(
                                '${room.roomCode} - ${room.name}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Vui lòng chọn phòng.';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            setState(() {
                              _selectedRoomId = value;
                            });
                          },
                        );
                      },
                    ),

                  const SizedBox(height: 20),
                  const Text(
                    '3. Chọn người thuê',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  if (_selectedPropertyId == null)
                    _buildFormNotice('Vui lòng chọn nhà trọ trước.')
                  else
                    StreamBuilder<List<TenantModel>>(
                      stream: _tenantsStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return _buildStreamError('Không thể tải người thuê.');
                        }

                        if (!snapshot.hasData) {
                          return const LinearProgressIndicator();
                        }

                        final tenants = snapshot.data!
                            .where(
                              (tenant) =>
                                  tenant.status == 'active' &&
                                  (tenant.roomId == null ||
                                      tenant.roomId!.isEmpty ||
                                      tenant.roomId == _selectedRoomId),
                            )
                            .toList();

                        if (tenants.isEmpty) {
                          _selectedTenantIds.clear();

                          return _buildFormNotice(
                            'Nhà trọ này chưa có người thuê đang hoạt động.',
                          );
                        }

                        _selectedTenantIds.removeWhere(
                          (id) => !tenants.any((tenant) => tenant.id == id),
                        );

                        return Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: tenants.map((tenant) {
                              return CheckboxListTile(
                                value: _selectedTenantIds.contains(tenant.id),
                                title: Text(
                                  tenant.fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(tenant.phone),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                dense: true,
                                onChanged: (checked) {
                                  setState(() {
                                    if (checked == true) {
                                      if (_selectedTenantIds.length >= 5) {
                                        widget.messenger.showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Mỗi hợp đồng tối đa 5 người thuê.',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      _selectedTenantIds.add(tenant.id);
                                    } else {
                                      _selectedTenantIds.remove(tenant.id);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),

                  const SizedBox(height: 8),
                  const Text(
                    'Có thể chọn tối đa 5 người thuê cùng hợp đồng.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 20),
                  const Text(
                    '4. Thông tin tài chính',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  _buildFormField(
                    controller: _rentController,
                    label: 'Giá thuê mỗi tháng',
                    hint: 'Ví dụ: 2500000',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final parsed = int.tryParse((value ?? '').trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Giá thuê phải lớn hơn 0.';
                      }
                      return null;
                    },
                  ),
                  _buildFormField(
                    controller: _depositController,
                    label: 'Tiền đặt cọc',
                    hint: 'Ví dụ: 2500000',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final parsed = int.tryParse((value ?? '').trim());
                      if (parsed == null || parsed < 0) {
                        return 'Tiền đặt cọc không hợp lệ.';
                      }
                      return null;
                    },
                  ),
                  _buildFormField(
                    controller: _paymentDayController,
                    label: 'Ngày thanh toán hằng tháng',
                    hint: '1 - 28',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final parsed = int.tryParse((value ?? '').trim());
                      if (parsed == null || parsed < 1 || parsed > 28) {
                        return 'Ngày thanh toán phải từ 1 đến 28.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 10),
                  const Text(
                    '5. Thời hạn hợp đồng',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  _buildDateSelector(
                    label: 'Ngày bắt đầu',
                    date: _startDate,
                    onTap: () async {
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );

                      if (selected == null || !mounted) return;

                      setState(() {
                        _startDate = selected;

                        if (!_endDate.isAfter(_startDate)) {
                          _endDate = DateTime(
                            _startDate.year + 1,
                            _startDate.month,
                            _startDate.day,
                          );
                        }

                        _dateError = null;
                      });
                    },
                  ),

                  const SizedBox(height: 10),

                  _buildDateSelector(
                    label: 'Ngày kết thúc',
                    date: _endDate,
                    onTap: () async {
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: _endDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );

                      if (selected == null || !mounted) return;

                      setState(() {
                        _endDate = selected;
                        _dateError = null;
                      });
                    },
                  ),

                  if (_dateError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _dateError!,
                      style: const TextStyle(
                        color: AppColors.overdue,
                        fontSize: 12,
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),
                  const Text(
                    '6. Ghi chú',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  _buildFormField(
                    controller: _noteController,
                    label: 'Ghi chú',
                    hint: 'Thông tin bổ sung (không bắt buộc)',
                    maxLines: 3,
                    required: false,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Lưu hợp đồng'),
          ),
        ],
      ),
    );
  }

  Widget _buildFormNotice(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      ),
    );
  }

  Widget _buildStreamError(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.overdue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.overdue, fontSize: 13),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool required = true,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng nhập $label.';
                }
                if (validator != null) {
                  return validator(value);
                }

                return null;
              }
            : validator,
      ),
    );
  }

  Widget _buildDateSelector({
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_month_outlined),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(widget.formatDate(date)),
      ),
    );
  }
}
