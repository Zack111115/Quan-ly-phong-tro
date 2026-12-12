import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';

import 'package:roomease/core/services/cloudinary_service.dart';
import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/properties/repositories/property_repository.dart';

import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/owner/rooms/viewmodels/room_view_model.dart';

class RoomListView extends StatefulWidget {
  final String? propertyId;

  const RoomListView({super.key, this.propertyId});

  @override
  State<RoomListView> createState() => _RoomListViewState();
}

class _RoomListViewState extends State<RoomListView> {
  final PropertyRepository _propertyRepository = PropertyRepository();
  final RoomViewModel _roomViewModel = RoomViewModel();

  final TextEditingController _searchController = TextEditingController();

  late final Stream<List<PropertyModel>> _propertiesStream;

  Stream<List<RoomModel>>? _roomsStream;
  String? _roomsStreamPropertyId;

  String? _selectedPropertyId;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();

    _selectedPropertyId = widget.propertyId;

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

    _roomViewModel.dispose();

    super.dispose();
  }

  Stream<List<RoomModel>> _getRoomsStream(String propertyId) {
    if (_roomsStream == null || _roomsStreamPropertyId != propertyId) {
      _roomsStreamPropertyId = propertyId;
      _roomsStream = _roomViewModel.watchRooms(propertyId);
    }

    return _roomsStream!;
  }

  void _resetRoomsStream() {
    _roomsStream = null;
    _roomsStreamPropertyId = null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý phòng')),
      body: StreamBuilder<List<PropertyModel>>(
        stream: _propertiesStream,
        builder: (context, propertySnapshot) {
          if (propertySnapshot.hasError) {
            return _buildError(
              'Không thể tải nhà trọ: ${AppErrorMessage.format(propertySnapshot.error!)}',
            );
          }

          if (!propertySnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final properties = propertySnapshot.data ?? [];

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

          return _buildRoomList(selectedProperty, properties);
        },
      ),
    );
  }

  Widget _buildRoomList(
    PropertyModel selectedProperty,
    List<PropertyModel> properties,
  ) {
    return StreamBuilder<List<RoomModel>>(
      key: ValueKey(selectedProperty.id),
      stream: _getRoomsStream(selectedProperty.id),
      builder: (context, roomSnapshot) {
        if (roomSnapshot.hasError) {
          return _buildError(
            'Không thể tải danh sách phòng: ${AppErrorMessage.format(roomSnapshot.error!)}',
          );
        }

        if (!roomSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final rooms = roomSnapshot.data ?? [];

        final filteredRooms = rooms.where((room) {
          return room.roomCode.toLowerCase().contains(_searchQuery) ||
              room.name.toLowerCase().contains(_searchQuery);
        }).toList();

        final available = rooms
            .where((room) => room.status == 'available')
            .length;

        final occupied = rooms
            .where((room) => room.status == 'occupied')
            .length;

        final maintenance = rooms
            .where((room) => room.status == 'maintenance')
            .length;

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
            await Future<void>.delayed(const Duration(milliseconds: 300));
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildPropertySelector(properties, selectedProperty),

              const SizedBox(height: 20),

              _buildStatistics(
                total: rooms.length,
                capacity: selectedProperty.totalRooms,
                available: available,
                occupied: occupied,
                maintenance: maintenance,
              ),

              const SizedBox(height: 20),

              _buildSearchAndAdd(
                selectedProperty,
                createdRoomCount: rooms.length,
              ),

              const SizedBox(height: 16),

              if (filteredRooms.isEmpty)
                _buildEmptyRooms()
              else
                ...filteredRooms.map(_buildRoomCard),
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
                  _resetRoomsStream();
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
    required int capacity,
    required int available,
    required int occupied,
    required int maintenance,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tổng quan phòng',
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
              'Phòng đã tạo',
              '$total / $capacity',
              Icons.meeting_room_outlined,
              Colors.blue,
            ),

            _buildStatCard(
              'Phòng trống',
              '$available',
              Icons.check_circle_outline,
              Colors.green,
            ),

            _buildStatCard(
              'Đang cho thuê',
              '$occupied',
              Icons.people_outline,
              Colors.orange,
            ),

            _buildStatCard(
              'Đang bảo trì',
              '$maintenance',
              Icons.build_outlined,
              Colors.red,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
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
                    value,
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

  Widget _buildSearchAndAdd(
    PropertyModel property, {
    required int createdRoomCount,
  }) {
    final totalCapacity = property.totalRooms;
    final isAtLimit = createdRoomCount >= totalCapacity;
    final remaining = totalCapacity - createdRoomCount;

    return Column(
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Tìm theo mã phòng hoặc tên phòng...',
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

        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: (isAtLimit ? Colors.orange : Colors.blue).withValues(
              alpha: 0.08,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: (isAtLimit ? Colors.orange : Colors.blue).withValues(
                alpha: 0.35,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isAtLimit ? Icons.warning_amber_rounded : Icons.info_outline,
                size: 18,
                color: isAtLimit ? Colors.orange.shade800 : Colors.blue.shade700,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAtLimit
                      ? 'Đã tạo đủ $createdRoomCount/$totalCapacity phòng theo quy mô nhà trọ. Hãy tăng tổng số phòng của nhà trọ nếu cần thêm.'
                      : 'Đã tạo $createdRoomCount/$totalCapacity phòng (còn có thể thêm $remaining phòng).',
                  style: TextStyle(
                    fontSize: 12,
                    color: isAtLimit
                        ? Colors.orange.shade900
                        : Colors.blue.shade900,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: isAtLimit
                ? null
                : () {
                    _showRoomDialog(
                      property: property,
                      createdRoomCount: createdRoomCount,
                    );
                  },
            icon: Icon(isAtLimit ? Icons.block : Icons.add),
            label: Text(
              isAtLimit
                  ? 'Đã đạt giới hạn ($createdRoomCount/$totalCapacity phòng)'
                  : 'Thêm phòng mới',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRoomCard(RoomModel room) {
    final status = _getStatusInfo(room.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: status.color.withValues(alpha: 0.12),
                  child: Icon(Icons.meeting_room_outlined, color: status.color),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        room.roomCode,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),

                      Text(room.name),
                    ],
                  ),
                ),

                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showRoomDialog(existingRoom: room);
                    }

                    if (value == 'maintenance') {
                      _changeRoomStatus(room, 'maintenance');
                    }

                    if (value == 'available') {
                      _changeRoomStatus(room, 'available');
                    }

                    if (value == 'toggle_public') {
                      _toggleRoomPublic(room);
                    }

                    if (value == 'delete') {
                      _confirmDelete(room);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined),
                          SizedBox(width: 8),
                          Text('Chỉnh sửa'),
                        ],
                      ),
                    ),

                    if (room.isAvailable)
                      const PopupMenuItem(
                        value: 'maintenance',
                        child: Row(
                          children: [
                            Icon(Icons.build_outlined, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Chuyển sang bảo trì'),
                          ],
                        ),
                      ),

                    if (room.isMaintenance)
                      const PopupMenuItem(
                        value: 'available',
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              color: Colors.green,
                            ),
                            SizedBox(width: 8),
                            Text('Hoàn tất bảo trì'),
                          ],
                        ),
                      ),

                    PopupMenuItem(
                      value: 'toggle_public',
                      child: Row(
                        children: [
                          Icon(
                            room.isPublic
                                ? Icons.public
                                : Icons.public_off,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            room.isPublic
                                ? 'Tắt công khai'
                                : 'Công khai cho Tenant',
                          ),
                        ],
                      ),
                    ),

                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline),
                          SizedBox(width: 8),
                          Text('Xóa phòng'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const Divider(height: 24),

            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _buildRoomInfo(Icons.layers_outlined, 'Tầng ${room.floor}'),

                _buildRoomInfo(Icons.square_foot, '${room.area} m²'),

                _buildRoomInfo(
                  Icons.payments_outlined,
                  _formatCurrency(room.rentPrice),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: status.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.label,
                  style: TextStyle(
                    color: status.color,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),

            if (room.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(room.description),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRoomInfo(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 17,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),

        const SizedBox(width: 5),

        Text(text),
      ],
    );
  }

  Future<void> _showRoomDialog({
    PropertyModel? property,
    RoomModel? existingRoom,
    int? createdRoomCount,
  }) async {
    final isEditing = existingRoom != null;
    final propertyId = existingRoom?.propertyId ?? property?.id;

    if (propertyId == null || !mounted) return;

    if (!isEditing &&
        property != null &&
        createdRoomCount != null &&
        createdRoomCount >= property.totalRooms) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Nhà trọ đã đạt giới hạn tối đa ${property.totalRooms} phòng.',
            ),
          ),
        );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RoomFormDialog(
        propertyId: propertyId,
        existingRoom: existingRoom,
        roomViewModel: _roomViewModel,
        messenger: messenger,
        getStatusInfo: _getStatusInfo,
        cleanError: _cleanError,
      ),
    );

    if (saved != true || !mounted) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isEditing ? 'Cập nhật phòng thành công.' : 'Thêm phòng thành công.',
          ),
        ),
      );
  }

  Future<void> _changeRoomStatus(RoomModel room, String newStatus) async {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;

    try {
      await _roomViewModel.updateRoomStatus(room.id, newStatus);

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              newStatus == 'maintenance'
                  ? 'Đã chuyển phòng ${room.roomCode} sang Đang bảo trì.'
                  : 'Đã chuyển phòng ${room.roomCode} về Phòng trống.',
            ),
          ),
        );
    } catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(_cleanError(error)),
            backgroundColor: errorColor,
          ),
        );
    }
  }

  Future<void> _toggleRoomPublic(RoomModel room) async {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;

    try {
      await _roomViewModel.toggleRoomPublic(room.id, !room.isPublic);

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              room.isPublic
                  ? 'Đã tắt công khai phòng ${room.roomCode}.'
                  : 'Đã công khai phòng ${room.roomCode} cho Tenant.',
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(_cleanError(error)),
            backgroundColor: errorColor,
          ),
        );
    }
  }

  Future<void> _confirmDelete(RoomModel room) async {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xác nhận xóa phòng'),

          content: Text(
            'Bạn có chắc chắn muốn xóa phòng ${room.roomCode} không?',
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),

            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    try {
      await _roomViewModel.deleteRoom(room.id);

      if (!mounted) return;

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Đã xóa phòng ${room.roomCode}.')),
        );
    } catch (error) {
      if (!mounted) return;

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_cleanError(error))));
    }
  }

  Widget _buildEmptyProperties() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.apartment_outlined, size: 64),

            SizedBox(height: 16),

            Text(
              'Bạn chưa có nhà trọ nào',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            SizedBox(height: 8),

            Text(
              'Hãy tạo nhà trọ trước khi thêm phòng.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyRooms() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Icon(Icons.meeting_room_outlined, size: 64),

          const SizedBox(height: 16),

          Text(
            _searchQuery.isEmpty
                ? 'Nhà trọ chưa có phòng nào'
                : 'Không tìm thấy phòng phù hợp',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 8),

          Text(
            _searchQuery.isEmpty
                ? 'Nhấn Thêm phòng mới để bắt đầu.'
                : 'Thử tìm kiếm bằng từ khóa khác.',
          ),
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
            const Icon(Icons.error_outline, size: 52, color: Colors.red),

            const SizedBox(height: 12),

            const Text(
              'Đã xảy ra lỗi',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),

            const SizedBox(height: 8),

            Text(message, textAlign: TextAlign.center),

            const SizedBox(height: 16),

            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _resetRoomsStream();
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

  ({String label, Color color}) _getStatusInfo(String status) {
    switch (status) {
      case 'occupied':
        return (label: 'Đang cho thuê', color: Colors.orange);

      case 'maintenance':
        return (label: 'Đang bảo trì', color: Colors.red);

      default:
        return (label: 'Phòng trống', color: Colors.green);
    }
  }

  String _formatCurrency(int amount) {
    final value = amount.toString();
    final buffer = StringBuffer();

    for (var i = 0; i < value.length; i++) {
      buffer.write(value[i]);

      final remaining = value.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return '${buffer.toString()} đ/tháng';
  }

  String _cleanError(Object error) {
    return AppErrorMessage.format(error);
  }
}

/// Hộp thoại thêm/chỉnh sửa phòng, tự giải phóng các controller khi đóng xong.
class _RoomFormDialog extends StatefulWidget {
  final String propertyId;
  final RoomModel? existingRoom;
  final RoomViewModel roomViewModel;
  final ScaffoldMessengerState messenger;
  final ({String label, Color color}) Function(String status) getStatusInfo;
  final String Function(Object error) cleanError;

  const _RoomFormDialog({
    required this.propertyId,
    required this.existingRoom,
    required this.roomViewModel,
    required this.messenger,
    required this.getStatusInfo,
    required this.cleanError,
  });

  @override
  State<_RoomFormDialog> createState() => _RoomFormDialogState();
}

class _RoomFormDialogState extends State<_RoomFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _floorController;
  late final TextEditingController _areaController;
  late final TextEditingController _rentController;
  late final TextEditingController _descriptionController;

  bool _isSaving = false;
  final List<String> _existingImageUrls = [];
  final List<PlatformFile> _pickedPhotos = [];
  late Set<String> _selectedAmenities;
  late String _selectedStatus;
  late bool _isPublic;

  bool get _isEditing => widget.existingRoom != null;

  @override
  void initState() {
    super.initState();
    final room = widget.existingRoom;

    _codeController = TextEditingController(text: room?.roomCode ?? '');
    _nameController = TextEditingController(text: room?.name ?? '');
    _floorController = TextEditingController(
      text: (room?.floor ?? 1).toString(),
    );
    _areaController = TextEditingController(text: room?.area.toString() ?? '');
    _rentController = TextEditingController(
      text: room?.rentPrice.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: room?.description ?? '',
    );
    _existingImageUrls
      ..clear()
      ..addAll(room?.imageUrls ?? const <String>[]);
    _selectedAmenities = room?.amenities.toSet() ?? <String>{};
    _selectedStatus = room?.status ?? 'available';
    _isPublic = room?.isPublic ?? false;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _floorController.dispose();
    _areaController.dispose();
    _rentController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result == null || !mounted) return;

    setState(() {
      for (final file in result.files) {
        if (_existingImageUrls.length + _pickedPhotos.length >= 10) break;
        _pickedPhotos.add(file);
      }
    });
  }

  Widget _buildPhotoPicker() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Hình ảnh thực tế của phòng',
        border: OutlineInputBorder(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(
            onPressed: _isSaving ? null : _pickPhotos,
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Chọn ảnh từ thiết bị'),
          ),
          const SizedBox(height: 8),
          if (_existingImageUrls.isNotEmpty || _pickedPhotos.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._existingImageUrls.asMap().entries.map((entry) {
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          entry.value,
                          width: 110,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: IconButton.filledTonal(
                          onPressed: _isSaving
                              ? null
                              : () => setState(
                                  () => _existingImageUrls.removeAt(entry.key),
                                ),
                          icon: const Icon(Icons.close, size: 16),
                        ),
                      ),
                    ],
                  );
                }),
                ..._pickedPhotos.asMap().entries.map((entry) {
                  final bytes = entry.value.bytes;
                  return Stack(
                    children: [
                      if (bytes != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            bytes,
                            width: 110,
                            height: 80,
                            fit: BoxFit.cover,
                          ),
                        ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: IconButton.filledTonal(
                          onPressed: _isSaving
                              ? null
                              : () => setState(
                                  () => _pickedPhotos.removeAt(entry.key),
                                ),
                          icon: const Icon(Icons.close, size: 16),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _saveRoom() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Bạn cần đăng nhập lại.');
      }

      final existingRoom = widget.existingRoom;

      if (!_isEditing) {
        await widget.roomViewModel.validateCanAddRoom(widget.propertyId);
      }

      final imageUrls = <String>[..._existingImageUrls];
      if (imageUrls.length + _pickedPhotos.length > 10) {
        throw Exception('Mỗi phòng tối đa 10 hình ảnh.');
      }

      for (final photo in _pickedPhotos) {
        final bytes = photo.bytes;
        if (bytes == null) {
          throw Exception('Không thể đọc file ${photo.name}.');
        }
        if (bytes.lengthInBytes > 10 * 1024 * 1024) {
          throw Exception('Mỗi ảnh phải nhỏ hơn 10 MB.');
        }

        final rawExtension = photo.extension ?? (photo.name.contains('.') ? photo.name.split('.').last : '');
        final extension = rawExtension.toLowerCase();
        if (extension != 'jpg' &&
            extension != 'jpeg' &&
            extension != 'png' &&
            extension != 'webp') {
          throw Exception('Chỉ hỗ trợ JPG, PNG hoặc WebP.');
        }

        final imageUrl = await CloudinaryService.uploadRoomImage(
          bytes: bytes,
          fileName: photo.name,
        );
        imageUrls.add(imageUrl);
      }

      final room = RoomModel(
        id: existingRoom?.id ?? '',
        ownerId: user.uid,
        propertyId: widget.propertyId,
        roomCode: _codeController.text.trim(),
        name: _nameController.text.trim(),
        floor: int.parse(_floorController.text.trim()),
        area: double.parse(_areaController.text.trim().replaceAll(',', '.')),
        rentPrice: int.parse(
          _rentController.text.trim().replaceAll('.', '').replaceAll(',', ''),
        ),
        status: _selectedStatus,
        description: _descriptionController.text.trim(),
        imageUrls: imageUrls,
        amenities: _selectedAmenities.toList(),
        isPublic: _isPublic,
        createdAt: existingRoom?.createdAt,
        updatedAt: existingRoom?.updatedAt,
      );

      if (_isEditing) {
        await widget.roomViewModel.updateRoom(room);
      } else {
        await widget.roomViewModel.addRoom(room);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      widget.messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(widget.cleanError(error)),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingRoom = widget.existingRoom;

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Text(_isEditing ? 'Chỉnh sửa phòng' : 'Thêm phòng mới'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTextField(
                    controller: _codeController,
                    label: 'Mã phòng',
                    hint: 'Ví dụ: A101',
                    icon: Icons.tag,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _nameController,
                    label: 'Tên phòng',
                    hint: 'Ví dụ: Phòng A101',
                    icon: Icons.meeting_room_outlined,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _floorController,
                    label: 'Tầng',
                    icon: Icons.layers_outlined,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _areaController,
                    label: 'Diện tích (m²)',
                    icon: Icons.square_foot,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _rentController,
                    label: 'Giá thuê (VNĐ/tháng)',
                    icon: Icons.payments_outlined,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _descriptionController,
                    label: 'Mô tả',
                    icon: Icons.description_outlined,
                    required: false,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  _buildPhotoPicker(),
                  const SizedBox(height: 12),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tiện nghi phòng',
                      border: OutlineInputBorder(),
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          const [
                            'Nước nóng',
                            'Full nội thất',
                            'Điều hòa',
                            'Máy giặt',
                            'Wifi',
                            'Bếp nấu',
                            'Bãi để xe',
                            'Bảo vệ',
                          ].map((amenity) {
                            final selected = _selectedAmenities.contains(
                              amenity,
                            );
                            return FilterChip(
                              label: Text(amenity),
                              selected: selected,
                              onSelected: (value) {
                                setState(() {
                                  if (value) {
                                    _selectedAmenities.add(amenity);
                                  } else {
                                    _selectedAmenities.remove(amenity);
                                  }
                                });
                              },
                            );
                          }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _isPublic,
                    onChanged: _isSaving
                        ? null
                        : (value) {
                            setState(() {
                              _isPublic = value;
                            });
                          },
                    title: const Text('Công khai tìm phòng'),
                    subtitle: const Text(
                      'Cho phép người thuê nhìn thấy phòng này ở mục Tìm phòng',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  if (_isEditing) ...[
                    const SizedBox(height: 12),
                    if (existingRoom!.isOccupied)
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Trạng thái',
                          helperText:
                              'Phòng đang cho thuê (đổi khi thanh lý hợp đồng)',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(
                          widget.getStatusInfo(existingRoom.status).label,
                        ),
                      )
                    else
                      DropdownButtonFormField<String>(
                        initialValue: _selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Trạng thái',
                          prefixIcon: Icon(Icons.info_outline),
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'available',
                            child: Text('Phòng trống'),
                          ),
                          DropdownMenuItem(
                            value: 'maintenance',
                            child: Text('Đang bảo trì'),
                          ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (value) {
                                if (value == null) return;
                                setState(() {
                                  _selectedStatus = value;
                                });
                              },
                      ),
                  ],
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
            onPressed: _isSaving ? null : _saveRoom,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isEditing ? 'Lưu thay đổi' : 'Thêm phòng'),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';

        if (required && text.isEmpty) {
          return 'Vui lòng nhập $label.';
        }

        if (text.isEmpty) return null;

        if (label == 'Mã phòng' && text.length > 30) {
          return 'Mã phòng tối đa 30 ký tự.';
        }

        if (label == 'Tên phòng' && text.length > 100) {
          return 'Tên phòng tối đa 100 ký tự.';
        }

        if (label == 'Tầng') {
          final number = int.tryParse(text);

          if (number == null || number < 1) {
            return 'Tầng phải là số nguyên từ 1 trở lên.';
          }
        }

        if (label == 'Diện tích (m²)') {
          final number = double.tryParse(text.replaceAll(',', '.'));

          if (number == null || number <= 0) {
            return 'Diện tích phải lớn hơn 0.';
          }
        }

        if (label == 'Giá thuê (VNĐ/tháng)') {
          final number = int.tryParse(
            text.replaceAll('.', '').replaceAll(',', ''),
          );

          if (number == null || number < 0) {
            return 'Giá thuê không hợp lệ.';
          }
        }

        return null;
      },
    );
  }
}
