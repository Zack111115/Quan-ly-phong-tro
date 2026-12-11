import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';

class RoomDetailView extends StatelessWidget {
  final RoomModel room;
  final String? propertyName;

  const RoomDetailView({super.key, required this.room, this.propertyName});

  String _formatCurrency(int amount) {
    return '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')} đ';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Chưa có thông tin';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    return '$day/$month/$year';
  }

  String get _statusLabel {
    switch (room.status) {
      case 'occupied':
        return 'Đang cho thuê';
      case 'maintenance':
        return 'Đang bảo trì';
      default:
        return 'Phòng trống';
    }
  }

  Color get _statusColor {
    switch (room.status) {
      case 'occupied':
        return Colors.orange;
      case 'maintenance':
        return Colors.red;
      default:
        return Colors.green;
    }
  }

  IconData get _statusIcon {
    switch (room.status) {
      case 'occupied':
        return Icons.people_outline;
      case 'maintenance':
        return Icons.build_outlined;
      default:
        return Icons.check_circle_outline;
    }
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontSize: 13)),
      subtitle: Text(
        value,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết phòng')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Thông tin chính của phòng.
          Container(
            padding: const EdgeInsets.all(22),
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
                if (propertyName != null) ...[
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
                          propertyName!,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Trạng thái phòng.
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _statusColor.withValues(alpha: 0.12),
                child: Icon(_statusIcon, color: _statusColor),
              ),
              title: const Text('Trạng thái phòng'),
              subtitle: Text(
                _statusLabel,
                style: TextStyle(
                  color: _statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Thông tin chi tiết.
          _buildSectionTitle('Thông tin phòng', Icons.info_outline),

          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  _buildInfoTile(
                    icon: Icons.meeting_room_outlined,
                    title: 'Mã phòng',
                    value: room.roomCode,
                  ),
                  const Divider(),
                  _buildInfoTile(
                    icon: Icons.home_outlined,
                    title: 'Tên phòng',
                    value: room.name,
                  ),
                  const Divider(),
                  _buildInfoTile(
                    icon: Icons.layers_outlined,
                    title: 'Tầng',
                    value: 'Tầng ${room.floor}',
                  ),
                  const Divider(),
                  _buildInfoTile(
                    icon: Icons.square_foot,
                    title: 'Diện tích',
                    value: '${room.area} m²',
                  ),
                  const Divider(),
                  _buildInfoTile(
                    icon: Icons.payments_outlined,
                    title: 'Giá thuê',
                    value: _formatCurrency(room.rentPrice),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Mô tả.
          _buildSectionTitle('Mô tả phòng', Icons.description_outlined),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                room.description.trim().isEmpty
                    ? 'Chưa có mô tả cho phòng này.'
                    : room.description,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Thời gian.
          _buildSectionTitle('Thông tin hệ thống', Icons.history),

          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  _buildInfoTile(
                    icon: Icons.calendar_today_outlined,
                    title: 'Ngày tạo',
                    value: _formatDate(room.createdAt),
                  ),
                  const Divider(),
                  _buildInfoTile(
                    icon: Icons.update,
                    title: 'Cập nhật lần cuối',
                    value: _formatDate(room.updatedAt),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
