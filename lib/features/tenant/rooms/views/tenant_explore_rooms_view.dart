import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/tenant/rooms/viewmodels/tenant_room_view_model.dart';
import 'package:roomease/features/tenant/rooms/views/tenant_room_detail_view.dart';

class TenantExploreRoomsView extends StatefulWidget {
  final String currentLanguage;

  const TenantExploreRoomsView({super.key, required this.currentLanguage});

  @override
  State<TenantExploreRoomsView> createState() => _TenantExploreRoomsViewState();
}

class _TenantExploreRoomsViewState extends State<TenantExploreRoomsView> {
  late final TenantRoomViewModel _viewModel;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _viewModel = TenantRoomViewModel();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _maxPriceController.dispose();
    _areaController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _openDetail(RoomModel room) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TenantRoomDetailView(
          room: room,
          currentLanguage: widget.currentLanguage,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Khám phá phòng trọ' : 'Explore Rooms',
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: _viewModel,
        builder: (context, _) {
          if (_viewModel.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (_viewModel.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 52, color: Colors.red),
                    const SizedBox(height: 12),
                    Text(_viewModel.error!),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _viewModel.refresh,
                      icon: const Icon(Icons.refresh),
                      label: Text(_isVi ? 'Thử lại' : 'Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final rooms = _viewModel.filteredRooms;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (v) => _viewModel.setSearchQuery(v),
                      decoration: InputDecoration(
                        hintText: _isVi
                            ? 'Tìm theo mã phòng, tên, nhà trọ...'
                            : 'Search by room code, name, property...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _viewModel.searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  _viewModel.setSearchQuery('');
                                },
                                icon: const Icon(Icons.clear),
                              )
                            : null,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _maxPriceController,
                            onChanged: (v) {
                              final p = int.tryParse(v.trim());
                              _viewModel.setMaxPrice(p);
                            },
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              hintText: _isVi ? 'Giá tối đa' : 'Max price',
                              prefixIcon: const Icon(Icons.attach_money),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _areaController,
                            onChanged: (v) => _viewModel.setAreaKeyword(v),
                            decoration: InputDecoration(
                              hintText: _isVi ? 'Khu vực' : 'Area',
                              prefixIcon: const Icon(Icons.location_on),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              _searchController.clear();
                              _maxPriceController.clear();
                              _areaController.clear();
                              _viewModel.clearFilters();
                            },
                            icon: const Icon(Icons.filter_list_off),
                            label: Text(_isVi ? 'Xóa lọc' : 'Clear filters'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: rooms.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 64,
                              color: AppColors.textSecondary.withValues(
                                alpha: 0.6,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _isVi
                                  ? 'Không tìm thấy phòng phù hợp'
                                  : 'No matching rooms found',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _isVi
                                  ? 'Hãy thử tìm kiếm bằng từ khóa khác.'
                                  : 'Try different keywords.',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: rooms.length,
                        itemBuilder: (context, index) {
                          final room = rooms[index];
                          return _RoomCard(
                            room: room,
                            isVi: _isVi,
                            onTap: () => _openDetail(room),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final RoomModel room;
  final bool isVi;
  final VoidCallback onTap;

  const _RoomCard({
    required this.room,
    required this.isVi,
    required this.onTap,
  });

  String _formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = room.imageUrls.isNotEmpty ? room.imageUrls.first : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl != null)
              Image.network(
                imageUrl,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => Container(
                  height: 150,
                  color: AppColors.border,
                  child: const Center(
                    child: Icon(Icons.image_not_supported_outlined),
                  ),
                ),
              )
            else
              Container(
                height: 150,
                color: AppColors.border,
                child: const Center(
                  child: Icon(Icons.meeting_room_outlined),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              room.roomCode,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              room.name,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.available.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Công khai',
                          style: TextStyle(
                            color: AppColors.available,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (room.propertyName.isNotEmpty)
                    Row(
                      children: [
                        const Icon(
                          Icons.apartment,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            room.propertyName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (room.propertyAddress.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            room.propertyAddress,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _InfoChip(icon: Icons.square_foot, text: '${room.area} m²'),
                      _InfoChip(
                        icon: Icons.payments_outlined,
                        text: isVi
                            ? '${_formatCurrency(room.rentPrice)} đ/tháng'
                            : '${_formatCurrency(room.rentPrice)} đ/month',
                      ),
                      _InfoChip(
                        icon: Icons.layers_outlined,
                        text: isVi ? 'Tầng ${room.floor}' : 'Floor ${room.floor}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
