import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';

class TenantRoomDetailView extends StatelessWidget {
  final RoomModel room;
  final String currentLanguage;

  const TenantRoomDetailView({
    super.key,
    required this.room,
    this.currentLanguage = 'vi',
  });

  bool get _isVi => currentLanguage == 'vi';

  String _formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return _isVi ? 'Chưa có thông tin' : 'Unavailable';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Widget _buildImage() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(16),
      ),
      child: room.imageUrls.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                room.imageUrls.first,
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (context, error, stack) => const Center(
                  child: Icon(Icons.image_not_supported_outlined),
                ),
              ),
            )
          : const Center(
              child: Icon(Icons.meeting_room_outlined, size: 64),
            ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.meeting_room_outlined,
            color: Colors.white,
            size: 44,
          ),
          const SizedBox(height: 16),
          Text(
            room.roomCode,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            room.name,
            style: const TextStyle(color: Colors.white, fontSize: 17),
          ),
          if (room.propertyName.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.apartment,
                  color: Colors.white70,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    room.propertyName,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        style: const TextStyle(fontSize: 13),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildDetails() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            _buildInfoTile(
              Icons.meeting_room_outlined,
              _isVi ? 'Mã phòng' : 'Room code',
              room.roomCode,
            ),
            const Divider(),
            _buildInfoTile(
              Icons.home_outlined,
              _isVi ? 'Tên phòng' : 'Room name',
              room.name,
            ),
            const Divider(),
            _buildInfoTile(
              Icons.apartment,
              _isVi ? 'Nhà trọ' : 'Property',
              room.propertyName.isNotEmpty
                  ? room.propertyName
                  : (_isVi ? 'Chưa có thông tin' : 'Unavailable'),
            ),
            const Divider(),
            _buildInfoTile(
              Icons.location_on_outlined,
              _isVi ? 'Địa chỉ' : 'Address',
              room.propertyAddress.isNotEmpty
                  ? room.propertyAddress
                  : (_isVi ? 'Chưa có thông tin' : 'Unavailable'),
            ),
            const Divider(),
            _buildInfoTile(
              Icons.layers_outlined,
              _isVi ? 'Tầng' : 'Floor',
              _isVi ? 'Tầng ${room.floor}' : 'Floor ${room.floor}',
            ),
            const Divider(),
            _buildInfoTile(
              Icons.square_foot,
              _isVi ? 'Diện tích' : 'Area',
              '${room.area} m²',
            ),
            const Divider(),
            _buildInfoTile(
              Icons.payments_outlined,
              _isVi ? 'Giá thuê' : 'Rent price',
              _isVi
                  ? '${_formatCurrency(room.rentPrice)} đ/tháng'
                  : '${_formatCurrency(room.rentPrice)} đ/month',
            ),
            const Divider(),
            _buildInfoTile(
              Icons.description_outlined,
              _isVi ? 'Mô tả' : 'Description',
              room.description.isNotEmpty
                  ? room.description
                  : (_isVi ? 'Chưa có mô tả.' : 'No description.'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            _buildInfoTile(
              Icons.calendar_today_outlined,
              _isVi ? 'Ngày tạo' : 'Created',
              _formatDate(room.createdAt),
            ),
            const Divider(),
            _buildInfoTile(
              Icons.update,
              _isVi ? 'Cập nhật lần cuối' : 'Last updated',
              _formatDate(room.updatedAt),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${room.roomCode} - ${room.name}',
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildImage(),
          const SizedBox(height: 20),
          _buildHeader(),
          const SizedBox(height: 24),
          Text(
            _isVi ? 'Thông tin phòng' : 'Room details',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildDetails(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _isVi
                          ? 'Chức năng liên hệ sẽ sớm được cập nhật.'
                          : 'Contact owner feature is available via Messages.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.chat_outlined),
              label: Text(_isVi ? 'Liên hệ chủ trọ' : 'Contact owner'),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _isVi ? 'Thông tin hệ thống' : 'System info',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildSystemInfo(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
