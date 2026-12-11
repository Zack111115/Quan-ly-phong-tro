import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_colors.dart';
import 'package:roomease/core/utils/app_error_message.dart';

import '../models/property_model.dart';
import '../viewmodels/property_view_model.dart';
import 'property_detail_view.dart';
import 'property_form_dialog.dart';

class PropertyListView extends StatefulWidget {
  const PropertyListView({super.key});

  @override
  State<PropertyListView> createState() => _PropertyListViewState();
}

class _PropertyListViewState extends State<PropertyListView> {
  final TextEditingController _searchController = TextEditingController();

  late final PropertyViewModel _viewModel;

  String _keyword = '';

  late Stream<List<PropertyModel>> _propertiesStream;

  @override
  void initState() {
    super.initState();

    _viewModel = PropertyViewModel();
    _propertiesStream = _viewModel.watchMyProperties();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();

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

  void _openDetail(PropertyModel property) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PropertyDetailView(property: property)),
    );
  }

  Future<void> _showPropertyDialog({PropertyModel? property}) async {
    final saved = await showDialog<PropertyFormValues>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PropertyFormDialog(
        property: property,
        onError: (error) => _showMessage(_readableError(error)),
        onSubmit: (values) async {
          if (property == null) {
            await _viewModel.addProperty(
              name: values.name,
              address: values.address,
              totalRooms: values.totalRooms,
              referenceRent: values.referenceRent,
              bankName: values.bankName,
              bankAccountName: values.bankAccountName,
              bankAccountNumber: values.bankAccountNumber,
            );
          } else {
            await _viewModel.updateProperty(
              property: property,
              name: values.name,
              address: values.address,
              totalRooms: values.totalRooms,
              referenceRent: values.referenceRent,
              bankName: values.bankName,
              bankAccountName: values.bankAccountName,
              bankAccountNumber: values.bankAccountNumber,
            );
          }
        },
      ),
    );

    if (!mounted || saved == null) return;

    _showMessage(
      property == null
          ? 'Đã thêm nhà trọ thành công.'
          : 'Đã cập nhật nhà trọ thành công.',
    );
  }

  Future<void> _confirmDelete(PropertyModel property) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xóa nhà trọ?'),
          content: Text(
            'Bạn có chắc chắn muốn xóa "${property.name}" không? '
            'Thao tác này không thể hoàn tác.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),

            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    try {
      await _viewModel.deleteProperty(property);

      _showMessage('Đã xóa nhà trọ.');
    } catch (error) {
      _showMessage(_readableError(error));
    }
  }

  String _readableError(Object error) {
    return AppErrorMessage.format(error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Quản lý nhà trọ',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: SafeArea(
        child: StreamBuilder<List<PropertyModel>>(
          stream: _propertiesStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _ErrorState(
                message: _readableError(snapshot.error!),
                onRetry: () {
                  setState(() {
                    _propertiesStream = _viewModel.watchMyProperties();
                  });
                },
              );
            }

            final allProperties = snapshot.data ?? <PropertyModel>[];

            final keyword = _keyword.trim().toLowerCase();

            final properties = allProperties.where((property) {
              return property.name.toLowerCase().contains(keyword) ||
                  property.address.toLowerCase().contains(keyword);
            }).toList();

            final totalRooms = allProperties.fold<int>(
              0,
              (sum, item) => sum + item.totalRooms,
            );

            final occupiedRooms = allProperties.fold<int>(
              0,
              (sum, item) => sum + item.occupiedRooms,
            );

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Tất cả nhà trọ',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Theo dõi các khu nhà trọ của bạn tại một nơi.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'Nhà trọ',
                        value: '${allProperties.length}',
                        icon: Icons.apartment,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: _SummaryCard(
                        title: 'Tổng số phòng',
                        value: '$totalRooms',
                        icon: Icons.meeting_room_outlined,
                        color: AppColors.occupied,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                _SummaryCard(
                  title: 'Phòng đang được thuê',
                  value: '$occupiedRooms / $totalRooms',
                  icon: Icons.people_outline,
                  color: AppColors.secondary,
                ),

                const SizedBox(height: 24),

                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _keyword = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Tìm theo tên hoặc địa chỉ...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _keyword.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();

                              setState(() {
                                _keyword = '';
                              });
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Danh sách nhà trọ',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(
                      '${properties.length} kết quả',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (properties.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.apartment_outlined,
                            size: 52,
                            color: AppColors.textSecondary.withValues(
                              alpha: 0.6,
                            ),
                          ),

                          const SizedBox(height: 12),

                          Text(
                            allProperties.isEmpty
                                ? 'Bạn chưa có nhà trọ nào.'
                                : 'Không tìm thấy nhà trọ phù hợp.',
                            textAlign: TextAlign.center,
                          ),

                          if (allProperties.isEmpty) ...[
                            const SizedBox(height: 6),

                            const Text(
                              'Nhấn “Thêm nhà trọ” để bắt đầu.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                else
                  ...properties.map((property) {
                    return _PropertyCard(
                      property: property,
                      formatCurrency: _formatCurrency,
                      onTap: () => _openDetail(property),
                      onEdit: () {
                        _showPropertyDialog(property: property);
                      },
                      onDelete: () {
                        _confirmDelete(property);
                      },
                    );
                  }),
              ],
            );
          },
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPropertyDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Thêm nhà trọ'),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48),

            const SizedBox(height: 12),

            Text(message, textAlign: TextAlign.center),

            const SizedBox(height: 16),

            ElevatedButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PropertyCard extends StatelessWidget {
  final PropertyModel property;
  final String Function(int) formatCurrency;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PropertyCard({
    required this.property,
    required this.formatCurrency,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final occupancy = property.totalRooms <= 0
        ? 0.0
        : property.occupiedRooms / property.totalRooms;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.apartment,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          property.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          property.address,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined),
                            SizedBox(width: 8),
                            Text('Chỉnh sửa'),
                          ],
                        ),
                      ),

                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Xóa nhà trọ'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 18),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _PropertyInfo(
                    label: 'Tổng phòng',
                    value: '${property.totalRooms}',
                  ),

                  _PropertyInfo(
                    label: 'Đang thuê',
                    value: '${property.occupiedRooms}',
                  ),

                  _PropertyInfo(
                    label: 'Còn trống',
                    value: '${property.availableRooms}',
                  ),
                ],
              ),

              const SizedBox(height: 16),

              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: occupancy.clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.secondary,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Giá thuê tham khảo',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  Text(
                    formatCurrency(property.referenceRent),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const Divider(height: 1),

              const SizedBox(height: 10),

              const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Xem chi tiết',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: 5),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 13,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PropertyInfo extends StatelessWidget {
  final String label;
  final String value;

  const _PropertyInfo({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),

        const SizedBox(height: 4),

        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
