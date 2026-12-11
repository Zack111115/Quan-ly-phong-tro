import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/admin/operations/repositories/admin_operations_repository.dart';
import 'package:roomease/features/admin/shared/admin_formatters.dart';
import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';

/// Màn hình theo dõi toàn bộ Nhà trọ & Phòng trên hệ thống cho Admin.
class AdminPropertiesView extends StatefulWidget {
  final String currentLanguage;
  final AdminOperationsRepository? repository;

  const AdminPropertiesView({
    super.key,
    required this.currentLanguage,
    this.repository,
  });

  @override
  State<AdminPropertiesView> createState() => _AdminPropertiesViewState();
}

class _AdminPropertiesViewState extends State<AdminPropertiesView> {
  late final AdminOperationsRepository _repository;
  late Stream<List<PropertyModel>> _propertiesStream;
  late Stream<List<RoomModel>> _roomsStream;

  final TextEditingController _searchController = TextEditingController();
  int _tabIndex = 0; // 0 = Nhà trọ, 1 = Phòng trọ
  String _searchQuery = '';
  String _roomStatusFilter = 'all';

  bool get _isVi => widget.currentLanguage == 'vi';

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? AdminOperationsRepository();
    _propertiesStream = _repository.watchProperties();
    _roomsStream = _repository.watchRooms();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _propertiesStream = _repository.watchProperties();
      _roomsStream = _repository.watchRooms();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isVi ? 'Nhà trọ & Phòng toàn hệ thống' : 'System Properties & Rooms',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment<int>(
                      value: 0,
                      icon: const Icon(Icons.apartment_outlined, size: 18),
                      label: Text(_isVi ? 'Nhà trọ' : 'Properties'),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      icon: const Icon(Icons.meeting_room_outlined, size: 18),
                      label: Text(_isVi ? 'Phòng trọ' : 'Rooms'),
                    ),
                  ],
                  selected: {_tabIndex},
                  onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: _isVi
                        ? 'Tìm theo tên, địa chỉ, mã phòng...'
                        : 'Search by name, address, room code...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                if (_tabIndex == 1) ...[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _roomFilterChip('all', _isVi ? 'Tất cả' : 'All'),
                        _roomFilterChip(
                          'available',
                          _isVi ? 'Còn trống' : 'Available',
                        ),
                        _roomFilterChip(
                          'occupied',
                          _isVi ? 'Đang thuê' : 'Occupied',
                        ),
                        _roomFilterChip(
                          'maintenance',
                          _isVi ? 'Bảo trì' : 'Maintenance',
                        ),
                        _roomFilterChip(
                          'public',
                          _isVi ? 'Công khai' : 'Public',
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _tabIndex == 0 ? _buildPropertiesList() : _buildRoomsList(),
          ),
        ],
      ),
    );
  }

  Widget _roomFilterChip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _roomStatusFilter == value,
        onSelected: (_) => setState(() => _roomStatusFilter = value),
      ),
    );
  }

  Widget _buildPropertiesList() {
    return StreamBuilder<List<PropertyModel>>(
      stream: _propertiesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppErrorMessage.format(snapshot.error!, isVietnamese: _isVi),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final list = (snapshot.data ?? []).where((p) {
          if (_searchQuery.isEmpty) return true;
          return p.name.toLowerCase().contains(_searchQuery) ||
              p.address.toLowerCase().contains(_searchQuery);
        }).toList();

        if (list.isEmpty) {
          return Center(
            child: Text(
              _isVi ? 'Không có nhà trọ phù hợp.' : 'No matching properties.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final p = list[index];
            final ratio =
                p.totalRooms == 0 ? 0.0 : (p.occupiedRooms / p.totalRooms);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.border),
              ),
              elevation: 0,
              color: AppColors.surface,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _showPropertyRooms(p),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.apartment_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  p.address,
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
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(
                            _isVi
                                ? 'Đang thuê: ${p.occupiedRooms}/${p.totalRooms} phòng'
                                : 'Occupied: ${p.occupiedRooms}/${p.totalRooms} rooms',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _isVi
                                ? 'Giá tham khảo: ${AdminFormatters.formatCurrency(p.referenceRent)}'
                                : 'Ref: ${AdminFormatters.formatCurrency(p.referenceRent)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio.clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: AppColors.background,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRoomsList() {
    return StreamBuilder<List<RoomModel>>(
      stream: _roomsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppErrorMessage.format(snapshot.error!, isVietnamese: _isVi),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final rooms = (snapshot.data ?? []).where((r) {
          final matchesQuery =
              _searchQuery.isEmpty ||
              r.roomCode.toLowerCase().contains(_searchQuery) ||
              r.name.toLowerCase().contains(_searchQuery) ||
              r.propertyName.toLowerCase().contains(_searchQuery) ||
              r.propertyAddress.toLowerCase().contains(_searchQuery);

          final matchesFilter = switch (_roomStatusFilter) {
            'public' => r.isPublic,
            'all' => true,
            _ => r.status == _roomStatusFilter,
          };
          return matchesQuery && matchesFilter;
        }).toList();

        if (rooms.isEmpty) {
          return Center(
            child: Text(
              _isVi ? 'Không có phòng phù hợp.' : 'No matching rooms.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: rooms.length,
          itemBuilder: (context, index) => _buildRoomTile(rooms[index]),
        );
      },
    );
  }

  Widget _buildRoomTile(RoomModel room) {
    final statusColor = switch (room.status) {
      'occupied' => AppColors.occupied,
      'maintenance' => AppColors.overdue,
      _ => AppColors.available,
    };

    final statusLabel = switch (room.status) {
      'occupied' => _isVi ? 'Đang thuê' : 'Occupied',
      'maintenance' => _isVi ? 'Bảo trì' : 'Maintenance',
      _ => _isVi ? 'Còn trống' : 'Available',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 0,
      color: AppColors.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.14),
          child: Icon(Icons.meeting_room_outlined, color: statusColor),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                '${room.roomCode} - ${room.name}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Text(
              AdminFormatters.formatCurrency(room.rentPrice),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                fontSize: 13,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (room.propertyName.isNotEmpty)
                Text(
                  room.propertyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _chip(statusLabel, statusColor),
                  if (room.isPublic)
                    _chip(
                      _isVi ? 'Công khai' : 'Public',
                      AppColors.primary,
                    ),
                  _chip('${room.area} m²', AppColors.textSecondary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  void _showPropertyRooms(PropertyModel property) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      property.address,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (property.bankName.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${property.bankName} • ${property.bankAccountNumber} (${property.bankAccountName})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: StreamBuilder<List<RoomModel>>(
                  stream: _roomsStream,
                  builder: (context, snapshot) {
                    final rooms = (snapshot.data ?? [])
                        .where((r) => r.propertyId == property.id)
                        .toList();
                    if (rooms.isEmpty) {
                      return Center(
                        child: Text(
                          _isVi
                              ? 'Nhà trọ chưa có phòng nào.'
                              : 'No rooms in this property yet.',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      );
                    }
                    return ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: rooms.length,
                      itemBuilder: (_, index) => _buildRoomTile(rooms[index]),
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
