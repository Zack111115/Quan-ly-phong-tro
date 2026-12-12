import 'package:material_ui/material_ui.dart';

import 'package:roomease/features/owner/properties/models/property_model.dart';

/// Kết quả người dùng nhập khi lưu thông tin nhà trọ.
typedef PropertyFormValues = ({
  String name,
  String address,
  int totalRooms,
  int referenceRent,
  String bankName,
  String bankAccountName,
  String bankAccountNumber,
});

/// Hộp thoại thêm hoặc chỉnh sửa nhà trọ, tự quản lý vòng đời các controller.
class PropertyFormDialog extends StatefulWidget {
  final PropertyModel? property;
  final int? createdRoomsCount;
  final Future<void> Function(PropertyFormValues values) onSubmit;
  final ValueChanged<Object> onError;

  const PropertyFormDialog({
    super.key,
    this.property,
    this.createdRoomsCount,
    required this.onSubmit,
    required this.onError,
  });

  @override
  State<PropertyFormDialog> createState() => _PropertyFormDialogState();
}

class _PropertyFormDialogState extends State<PropertyFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _roomsController;
  late final TextEditingController _priceController;
  late final TextEditingController _bankAccountNameController;
  late final TextEditingController _bankAccountNumberController;
  String _selectedBank = '';

  bool _isSubmitting = false;

  bool get _isEditing => widget.property != null;

  @override
  void initState() {
    super.initState();
    final property = widget.property;

    _nameController = TextEditingController(text: property?.name ?? '');
    _addressController = TextEditingController(text: property?.address ?? '');
    _roomsController = TextEditingController(
      text: property == null ? '' : property.totalRooms.toString(),
    );
    _priceController = TextEditingController(
      text: property == null ? '' : property.referenceRent.toString(),
    );
    _selectedBank = property?.bankName ?? '';
    _bankAccountNameController = TextEditingController(
      text: property?.bankAccountName ?? '',
    );
    _bankAccountNumberController = TextEditingController(
      text: property?.bankAccountNumber ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _roomsController.dispose();
    _priceController.dispose();
    _bankAccountNameController.dispose();
    _bankAccountNumberController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final values = (
      name: _nameController.text.trim(),
      address: _addressController.text.trim(),
      totalRooms: int.parse(_roomsController.text.trim()),
      referenceRent: int.parse(_priceController.text.trim()),
      bankName: _selectedBank,
      bankAccountName: _bankAccountNameController.text.trim(),
      bankAccountNumber: _bankAccountNumberController.text.trim(),
    );

    try {
      await widget.onSubmit(values);
      if (!mounted) return;
      Navigator.pop(context, values);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      widget.onError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.property;

    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: Text(_isEditing ? 'Chỉnh sửa nhà trọ' : 'Thêm nhà trọ'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Tên nhà trọ',
                      prefixIcon: Icon(Icons.home_work_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vui lòng nhập tên nhà trọ.';
                      }
                      if (value.trim().length > 100) {
                        return 'Tên nhà trọ tối đa 100 ký tự.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _addressController,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Địa chỉ',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vui lòng nhập địa chỉ.';
                      }
                      if (value.trim().length > 250) {
                        return 'Địa chỉ tối đa 250 ký tự.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _roomsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Tổng số phòng',
                      prefixIcon: Icon(Icons.meeting_room_outlined),
                    ),
                    validator: (value) {
                      final number = int.tryParse(value?.trim() ?? '');
                      if (number == null || number <= 0) {
                        return 'Số phòng phải lớn hơn 0.';
                      }
                      if (property != null && number < property.occupiedRooms) {
                        return 'Không thể ít hơn số phòng đang thuê.';
                      }
                      if (widget.createdRoomsCount != null &&
                          number < widget.createdRoomsCount!) {
                        return 'Không thể ít hơn số phòng đã tạo (${widget.createdRoomsCount}).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Giá thuê tham khảo (VNĐ)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (value) {
                      final number = int.tryParse(value?.trim() ?? '');
                      if (number == null || number < 0) {
                        return 'Vui lòng nhập giá thuê hợp lệ.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedBank.isEmpty ? null : _selectedBank,
                    decoration: const InputDecoration(
                      labelText: 'Ngân hàng nhận thanh toán',
                      prefixIcon: Icon(Icons.account_balance_outlined),
                    ),
                    items:
                        const [
                              'MB Bank',
                              'Vietcombank',
                              'VietinBank',
                              'Techcombank',
                              'BIDV',
                              'VPBank',
                              'TPBank',
                              'ACB',
                              'Sacombank',
                              'Agribank',
                              'Khác',
                            ]
                            .map(
                              (bank) => DropdownMenuItem(
                                value: bank,
                                child: Text(bank),
                              ),
                            )
                            .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedBank = value ?? ''),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bankAccountNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Tên chủ tài khoản',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bankAccountNumberController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Số tài khoản',
                      prefixIcon: Icon(Icons.pin_outlined),
                    ),
                    validator: (value) {
                      final accountNumber = value?.trim() ?? '';
                      if (accountNumber.isNotEmpty &&
                          !RegExp(r'^\d{6,20}$').hasMatch(accountNumber)) {
                        return 'Số tài khoản chỉ gồm 6-20 chữ số.';
                      }
                      return null;
                    },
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
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isEditing ? 'Lưu thay đổi' : 'Thêm nhà trọ'),
          ),
        ],
      ),
    );
  }
}
