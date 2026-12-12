import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';

import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/properties/viewmodels/property_view_model.dart';
import 'package:roomease/features/owner/properties/views/property_form_dialog.dart';

import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/owner/rooms/viewmodels/room_view_model.dart';
import 'package:roomease/features/owner/rooms/views/room_list_view.dart';
import 'package:roomease/features/services/property_service_view.dart';
import 'package:roomease/features/owner/rooms/views/room_detail_view.dart';

class PropertyDetailView extends StatefulWidget {
  final PropertyModel property;

  const PropertyDetailView({super.key, required this.property});

  @override
  State<PropertyDetailView> createState() => _PropertyDetailViewState();
}

class _PropertyDetailViewState extends State<PropertyDetailView> {
  late final RoomViewModel _roomViewModel;
  late final PropertyViewModel _propertyViewModel;
  late final Stream<List<RoomModel>> _roomsStream;

  late PropertyModel _property;
  int? _createdRoomsCount;

  @override
  void initState() {
    super.initState();

    _property = widget.property;

    _roomViewModel = RoomViewModel();
    _propertyViewModel = PropertyViewModel();

    _roomsStream = _roomViewModel.watchRooms(_property.id);
  }

  @override
  void dispose() {
    _roomViewModel.dispose();
    _propertyViewModel.dispose();
    super.dispose();
  }

  String _formatCurrency(int amount) {
    return '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')} đ';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _readableError(Object error) {
    return AppErrorMessage.format(error);
  }

  Future<void> _showEditDialog() async {
    final updatedValues = await showDialog<PropertyFormValues>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PropertyFormDialog(
        property: _property,
        createdRoomsCount: _createdRoomsCount,
        onError: (error) => _showMessage(_readableError(error)),
        onSubmit: (values) => _propertyViewModel.updateProperty(
          property: _property,
          name: values.name,
          address: values.address,
          totalRooms: values.totalRooms,
          referenceRent: values.referenceRent,
          bankName: values.bankName,
          bankAccountName: values.bankAccountName,
          bankAccountNumber: values.bankAccountNumber,
        ),
      ),
    );

    if (!mounted || updatedValues == null) return;

    setState(() {
      _property = PropertyModel(
        id: _property.id,
        ownerId: _property.ownerId,
        name: updatedValues.name,
        address: updatedValues.address,
        totalRooms: updatedValues.totalRooms,
        occupiedRooms: _property.occupiedRooms,
        referenceRent: updatedValues.referenceRent,
        bankName: updatedValues.bankName,
        bankAccountName: updatedValues.bankAccountName,
        bankAccountNumber: updatedValues.bankAccountNumber,
        createdAt: _property.createdAt,
        updatedAt: DateTime.now(),
      );
    });

    _showMessage('Cập nhật nhà trọ thành công.');
  }

  void _openRoomManagement() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RoomListView(propertyId: _property.id)),
    );
  }

  void _openRoomDetail(RoomModel room) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RoomDetailView(room: room, propertyName: _property.name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết nhà trọ'),
        actions: [
          IconButton(
            tooltip: 'Quản lý dịch vụ',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PropertyServiceView(
                    propertyId: _property.id,
                    propertyName: _property.name,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.miscellaneous_services_outlined),
          ),
          IconButton(
            tooltip: 'Chỉnh sửa',
            onPressed: _showEditDialog,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: StreamBuilder<List<RoomModel>>(
        stream: _roomsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Không thể tải thông tin phòng:\n'
                  '${_readableError(snapshot.error!)}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rooms = snapshot.data ?? [];
          _createdRoomsCount = rooms.length;

          final total = rooms.length;

          final available = rooms
              .where((room) => room.status == 'available')
              .length;

          final occupied = rooms
              .where((room) => room.status == 'occupied')
              .length;

          final maintenance = rooms
              .where((room) => room.status == 'maintenance')
              .length;

          final occupancy = total == 0 ? 0.0 : occupied / total;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Thông tin nhà trọ.
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.apartment, color: Colors.white, size: 42),
                    const SizedBox(height: 16),
                    Text(
                      _property.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: Colors.white70,
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _property.address,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Tổng quan nhà trọ',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 14),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.7,
                children: [
                  _StatCard(
                    title: 'Tổng số phòng',
                    value: '$total / ${_property.totalRooms}',
                    icon: Icons.meeting_room_outlined,
                    color: Colors.blue,
                  ),
                  _StatCard(
                    title: 'Phòng trống',
                    value: '$available',
                    icon: Icons.check_circle_outline,
                    color: Colors.green,
                  ),
                  _StatCard(
                    title: 'Đang cho thuê',
                    value: '$occupied',
                    icon: Icons.people_outline,
                    color: Colors.orange,
                  ),
                  _StatCard(
                    title: 'Đang bảo trì',
                    value: '$maintenance',
                    icon: Icons.build_outlined,
                    color: Colors.red,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Tỷ lệ lấp đầy.
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tỷ lệ lấp đầy',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: occupancy,
                        minHeight: 9,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      const SizedBox(height: 8),
                      Text('${(occupancy * 100).toStringAsFixed(1)}%'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Giá thuê.
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.payments_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Giá thuê tham khảo'),
                  subtitle: Text(
                    _formatCurrency(_property.referenceRent),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Danh sách phòng.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Phòng thuộc nhà trọ',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  TextButton(
                    onPressed: _openRoomManagement,
                    child: const Text('Xem tất cả'),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              if (rooms.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.meeting_room_outlined,
                          size: 42,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 10),
                        const Text('Nhà trọ chưa có phòng nào.'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _openRoomManagement,
                          icon: const Icon(Icons.add),
                          label: const Text('Thêm phòng'),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                ...rooms
                    .take(5)
                    .map(
                      (room) => _RoomPreviewCard(
                        room: room,
                        onTap: () => _openRoomDetail(room),
                      ),
                    ),
                if (rooms.length > 5)
                  Align(
                    alignment: Alignment.center,
                    child: TextButton(
                      onPressed: _openRoomManagement,
                      child: Text('Xem thêm ${rooms.length - 5} phòng'),
                    ),
                  ),
              ],

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _openRoomManagement,
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Quản lý tất cả phòng'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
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
}

class _RoomPreviewCard extends StatelessWidget {
  final RoomModel room;
  final VoidCallback onTap;

  const _RoomPreviewCard({required this.room, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (room.status) {
      'occupied' => ('Đang cho thuê', Colors.orange),
      'maintenance' => ('Đang bảo trì', Colors.red),
      _ => ('Phòng trống', Colors.green),
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(Icons.meeting_room_outlined, color: color),
        ),
        title: Text(
          '${room.roomCode} - ${room.name}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('Tầng ${room.floor} • ${room.area} m²'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
