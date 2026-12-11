import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'property_service_model.dart';
import 'property_service_repository.dart';

class PropertyServiceView extends StatefulWidget {
  final String propertyId;
  final String propertyName;
  final String currentLanguage;

  const PropertyServiceView({
    super.key,
    required this.propertyId,
    required this.propertyName,
    this.currentLanguage = 'vi',
  });

  @override
  State<PropertyServiceView> createState() => _PropertyServiceViewState();
}

class _PropertyServiceViewState extends State<PropertyServiceView> {
  final _repository = PropertyServiceRepository();

  bool get _isVi => widget.currentLanguage == 'vi';

  String _formatCurrency(int amount) {
    return '${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')} đ';
  }

  Future<void> _showForm({PropertyServiceModel? service}) async {
    final nameController = TextEditingController(text: service?.name ?? '');
    final priceController = TextEditingController(
      text: service == null ? '' : service.unitPrice.toString(),
    );
    final unitController = TextEditingController(
      text: service?.unit ?? 'tháng',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          service == null
              ? (_isVi ? 'Thêm dịch vụ' : 'Add service')
              : (_isVi ? 'Sửa dịch vụ' : 'Edit service'),
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: _isVi ? 'Tên dịch vụ' : 'Service name',
                  hintText: _isVi
                      ? 'Ví dụ: Gửi xe, Internet'
                      : 'e.g. Parking, Internet',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _isVi ? 'Đơn giá (VNĐ)' : 'Unit price (VND)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: unitController,
                decoration: InputDecoration(
                  labelText: _isVi ? 'Đơn vị tính' : 'Unit',
                  hintText: _isVi
                      ? 'tháng, xe, người...'
                      : 'month, vehicle, person...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_isVi ? 'Hủy' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_isVi ? 'Lưu' : 'Save'),
          ),
        ],
      ),
    );

    if (saved != true || !mounted) {
      nameController.dispose();
      priceController.dispose();
      unitController.dispose();
      return;
    }

    try {
      final price =
          int.tryParse(
            priceController.text.replaceAll(RegExp(r'[.,\s]'), ''),
          ) ??
          -1;
      if (service == null) {
        await _repository.addService(
          propertyId: widget.propertyId,
          name: nameController.text,
          unitPrice: price,
          unit: unitController.text,
        );
      } else {
        await _repository.updateService(
          service: service,
          name: nameController.text,
          unitPrice: price,
          unit: unitController.text,
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppErrorMessage.format(error, isVietnamese: _isVi)),
        ),
      );
    } finally {
      nameController.dispose();
      priceController.dispose();
      unitController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isVi
              ? 'Dịch vụ - ${widget.propertyName}'
              : 'Services - ${widget.propertyName}',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        icon: const Icon(Icons.add),
        label: Text(_isVi ? 'Thêm dịch vụ' : 'Add service'),
      ),
      body: StreamBuilder<List<PropertyServiceModel>>(
        stream: _repository.watchPropertyServices(widget.propertyId),
        builder: (context, snapshot) {
          final services = snapshot.data ?? const <PropertyServiceModel>[];
          if (snapshot.hasError) {
            return Center(
              child: Text(
                _isVi ? 'Không thể tải dịch vụ.' : 'Could not load services.',
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (services.isEmpty) {
            return Center(
              child: Text(_isVi ? 'Chưa có dịch vụ nào.' : 'No services yet.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: services.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final service = services[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.miscellaneous_services_outlined),
                  title: Text(service.name),
                  subtitle: Text(
                    '${_formatCurrency(service.unitPrice)} / ${service.unit}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') {
                        await _showForm(service: service);
                      } else if (value == 'deactivate') {
                        await _repository.deactivateService(service);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(_isVi ? 'Sửa' : 'Edit'),
                      ),
                      PopupMenuItem(
                        value: 'deactivate',
                        child: Text(_isVi ? 'Ngừng' : 'Deactivate'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
