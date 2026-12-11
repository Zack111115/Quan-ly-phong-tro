import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/contracts/repositories/contract_repository.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/invoices/viewmodels/invoice_view_model.dart';

class InvoiceFormView extends StatefulWidget {
  const InvoiceFormView({super.key});

  @override
  State<InvoiceFormView> createState() => _InvoiceFormViewState();
}

class _InvoiceFormViewState extends State<InvoiceFormView> {
  final _formKey = GlobalKey<FormState>();

  late final ContractRepository _contractRepository;
  late final InvoiceViewModel _invoiceViewModel;

  late final Stream<List<ContractModel>> _contractStream;

  String? _selectedContractId;

  late int _billingMonth;
  late int _billingYear;

  late DateTime _dueDate;

  final _electricityPreviousController = TextEditingController();
  final _electricityCurrentController = TextEditingController();
  final _electricityPriceController = TextEditingController();

  final _waterPreviousController = TextEditingController();
  final _waterCurrentController = TextEditingController();
  final _waterPriceController = TextEditingController();

  final _otherDescriptionController = TextEditingController();
  final _otherAmountController = TextEditingController();
  final _noteController = TextEditingController();

  final List<_ServiceInput> _services = [];

  @override
  void initState() {
    super.initState();

    _contractRepository = ContractRepository();
    _invoiceViewModel = InvoiceViewModel();

    _contractStream = _contractRepository.watchMyContracts();

    final now = DateTime.now();

    _billingMonth = now.month;
    _billingYear = now.year;

    _dueDate = DateTime(now.year, now.month, 5);

    // Giá trị mặc định để chủ trọ có thể điều chỉnh.
    _electricityPriceController.text = '3500';
    _waterPriceController.text = '15000';
    _otherAmountController.text = '0';
  }

  @override
  void dispose() {
    _electricityPreviousController.dispose();
    _electricityCurrentController.dispose();
    _electricityPriceController.dispose();

    _waterPreviousController.dispose();
    _waterCurrentController.dispose();
    _waterPriceController.dispose();

    _otherDescriptionController.dispose();
    _otherAmountController.dispose();
    _noteController.dispose();

    for (final service in _services) {
      service.dispose();
    }

    _invoiceViewModel.dispose();

    super.dispose();
  }

  // =====================================================
  // CHỌN HỢP ĐỒNG
  // =====================================================

  ContractModel? _findSelectedContract(List<ContractModel> contracts) {
    if (_selectedContractId == null) return null;

    for (final contract in contracts) {
      if (contract.id == _selectedContractId) {
        return contract;
      }
    }

    return null;
  }

  // =====================================================
  // ĐỌC GIÁ TRỊ NHẬP
  // =====================================================

  double _readDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim().replaceAll(',', '.')) ?? 0;
  }

  int _readInt(TextEditingController controller) {
    return int.tryParse(controller.text.trim()) ?? 0;
  }

  // =====================================================
  // TÍNH TIỀN
  // =====================================================

  double get _electricityUsed {
    final result =
        _readDouble(_electricityCurrentController) -
        _readDouble(_electricityPreviousController);

    return result < 0 ? 0 : result;
  }

  double get _waterUsed {
    final result =
        _readDouble(_waterCurrentController) -
        _readDouble(_waterPreviousController);

    return result < 0 ? 0 : result;
  }

  int get _electricityAmount {
    return (_electricityUsed * _readInt(_electricityPriceController)).round();
  }

  int get _waterAmount {
    return (_waterUsed * _readInt(_waterPriceController)).round();
  }

  int get _serviceAmount {
    return _services.fold<int>(0, (total, service) => total + service.amount);
  }

  int get _otherAmount {
    return _readInt(_otherAmountController);
  }

  int _calculateTotal(ContractModel? contract) {
    return InvoiceModel.calculateTotal(
      rentAmount: contract?.monthlyRent ?? 0,
      electricityAmount: _electricityAmount,
      waterAmount: _waterAmount,
      serviceAmount: _serviceAmount,
      otherAmount: _otherAmount,
    );
  }

  // =====================================================
  // ĐỊNH DẠNG TIỀN
  // =====================================================

  String _formatCurrency(int amount) {
    final value = amount.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < value.length; i++) {
      buffer.write(value[i]);

      final remaining = value.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return '${buffer.toString()} đ';
  }

  // =====================================================
  // THÊM DỊCH VỤ
  // =====================================================

  void _addService() {
    if (_services.length >= 30) {
      _showMessage('Mỗi hóa đơn tối đa 30 dịch vụ.');
      return;
    }

    setState(() {
      _services.add(_ServiceInput());
    });
  }

  void _removeService(int index) {
    setState(() {
      final service = _services.removeAt(index);
      service.dispose();
    });
  }

  // =====================================================
  // CHỌN HẠN THANH TOÁN
  // =====================================================

  Future<void> _selectDueDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Chọn hạn thanh toán',
      cancelText: 'Hủy',
      confirmText: 'Xác nhận',
    );

    if (selected == null || !mounted) return;

    setState(() {
      _dueDate = selected;
    });
  }

  // =====================================================
  // ĐỊNH DẠNG NGÀY
  // =====================================================

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // =====================================================
  // TẠO HÓA ĐƠN
  // =====================================================

  Future<void> _submit(ContractModel? contract) async {
    if (contract == null) {
      _showMessage('Vui lòng chọn hợp đồng.');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_electricityUsed < 0 || _waterUsed < 0) {
      _showMessage('Chỉ số mới không được nhỏ hơn chỉ số cũ.');
      return;
    }

    final serviceItems = <InvoiceServiceItem>[];

    for (final service in _services) {
      final name = service.nameController.text.trim();

      if (name.isEmpty) {
        _showMessage('Vui lòng nhập tên tất cả dịch vụ.');
        return;
      }

      final quantity = _readDouble(service.quantityController);
      final unitPrice = _readInt(service.priceController);

      if (quantity <= 0 || unitPrice < 0) {
        _showMessage('Thông tin dịch vụ không hợp lệ.');
        return;
      }

      serviceItems.add(
        InvoiceServiceItem(
          name: name,
          quantity: quantity,
          unitPrice: unitPrice,
          amount: (quantity * unitPrice).round(),
        ),
      );
    }

    final otherAmount = _readInt(_otherAmountController);

    if (otherAmount < 0) {
      _showMessage('Khoản phát sinh không hợp lệ.');
      return;
    }

    final result = await _invoiceViewModel.createInvoice(
      contract: contract,
      billingMonth: _billingMonth,
      billingYear: _billingYear,
      dueDate: _dueDate,
      electricityPrevious: _readDouble(_electricityPreviousController),
      electricityCurrent: _readDouble(_electricityCurrentController),
      electricityUnitPrice: _readInt(_electricityPriceController),
      waterPrevious: _readDouble(_waterPreviousController),
      waterCurrent: _readDouble(_waterCurrentController),
      waterUnitPrice: _readInt(_waterPriceController),
      serviceItems: serviceItems,
      otherDescription: _otherDescriptionController.text.trim(),
      otherAmount: otherAmount,
      note: _noteController.text.trim(),
    );

    if (!mounted) return;

    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tạo hóa đơn thành công.'),
          backgroundColor: Color(0xFF28A879),
        ),
      );

      Navigator.pop(context, true);
    } else {
      _showMessage(_invoiceViewModel.errorMessage ?? 'Không thể tạo hóa đơn.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // =====================================================
  // GIAO DIỆN CHÍNH
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        title: const Text(
          'Tạo hóa đơn',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF173F35),
        elevation: 0,
      ),
      body: StreamBuilder<List<ContractModel>>(
        stream: _contractStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Không thể tải danh sách hợp đồng:\n${AppErrorMessage.format(snapshot.error!)}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final allContracts = snapshot.data ?? [];

          final contracts = allContracts.where((contract) {
            return contract.displayStatus != ContractStatus.expired &&
                contract.displayStatus != ContractStatus.terminated;
          }).toList();

          final selectedContract = _findSelectedContract(contracts);

          return _buildForm(contracts, selectedContract);
        },
      ),
    );
  }

  // =====================================================
  // FORM
  // =====================================================

  Widget _buildForm(
    List<ContractModel> contracts,
    ContractModel? selectedContract,
  ) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionTitle('Thông tin hợp đồng', Icons.description_outlined),

          const SizedBox(height: 12),

          _buildContractDropdown(contracts),

          if (contracts.isEmpty) ...[
            const SizedBox(height: 12),
            _buildNotice('Hiện chưa có hợp đồng còn hiệu lực để tạo hóa đơn.'),
          ],

          if (selectedContract != null) ...[
            const SizedBox(height: 12),
            _buildContractInformation(selectedContract),
          ],

          const SizedBox(height: 24),

          _buildSectionTitle('Kỳ hóa đơn', Icons.calendar_month_outlined),

          const SizedBox(height: 12),

          _buildBillingPeriod(),

          const SizedBox(height: 12),

          _buildDueDate(),

          const SizedBox(height: 24),

          _buildSectionTitle('Tiền điện', Icons.electric_bolt_outlined),

          const SizedBox(height: 12),

          _buildMeterInputs(
            previousController: _electricityPreviousController,
            currentController: _electricityCurrentController,
            priceController: _electricityPriceController,
            unit: 'kWh',
            amount: _electricityAmount,
            used: _electricityUsed,
          ),

          const SizedBox(height: 24),

          _buildSectionTitle('Tiền nước', Icons.water_drop_outlined),

          const SizedBox(height: 12),

          _buildMeterInputs(
            previousController: _waterPreviousController,
            currentController: _waterCurrentController,
            priceController: _waterPriceController,
            unit: 'm³',
            amount: _waterAmount,
            used: _waterUsed,
          ),

          const SizedBox(height: 24),

          _buildServiceSection(),

          const SizedBox(height: 24),

          _buildOtherSection(),

          const SizedBox(height: 24),

          _buildNoteSection(),

          const SizedBox(height: 24),

          _buildTotalSection(selectedContract),

          const SizedBox(height: 24),

          _buildSubmitButton(selectedContract),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // =====================================================
  // CHỌN HỢP ĐỒNG
  // =====================================================

  Widget _buildContractDropdown(List<ContractModel> contracts) {
    return DropdownButtonFormField<String>(
      key: ValueKey(contracts.map((contract) => contract.id).join(',')),
      initialValue: _findSelectedContract(contracts)?.id,
      isExpanded: true,
      decoration: _inputDecoration('Chọn hợp đồng'),
      hint: const Text('Chọn hợp đồng thuê phòng'),
      items: contracts.map((contract) {
        return DropdownMenuItem<String>(
          value: contract.id,
          child: Text(
            '${contract.contractCode} - ${contract.roomName}',
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedContractId = value;
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Vui lòng chọn hợp đồng.';
        }

        return null;
      },
    );
  }

  Widget _buildContractInformation(ContractModel contract) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F2ED),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInformationRow('Nhà trọ', contract.propertyName),
          _buildInformationRow('Phòng', contract.roomName),
          _buildInformationRow('Người thuê', contract.tenantNames.join(', ')),
          _buildInformationRow(
            'Tiền thuê',
            _formatCurrency(contract.monthlyRent),
          ),
          _buildInformationRow('Mã hợp đồng', contract.contractCode),
        ],
      ),
    );
  }

  Widget _buildInformationRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              title,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF173F35),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // KỲ HÓA ĐƠN
  // =====================================================

  Widget _buildBillingPeriod() {
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: _billingMonth,
            decoration: _inputDecoration('Tháng'),
            items: List.generate(12, (index) {
              final month = index + 1;

              return DropdownMenuItem(
                value: month,
                child: Text('Tháng $month'),
              );
            }),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _billingMonth = value;
              });
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: _billingYear,
            decoration: _inputDecoration('Năm'),
            items: List.generate(6, (index) {
              final year = DateTime.now().year - 2 + index;

              return DropdownMenuItem(
                value: year,
                child: Text(year.toString()),
              );
            }),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _billingYear = value;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDueDate() {
    return InkWell(
      onTap: _selectDueDate,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: _inputDecoration('Hạn thanh toán'),
        child: Row(
          children: [
            const Icon(Icons.event_outlined, color: Color(0xFF28A879)),
            const SizedBox(width: 10),
            Text(_formatDate(_dueDate)),
            const Spacer(),
            const Icon(Icons.keyboard_arrow_down),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // CHỈ SỐ ĐIỆN, NƯỚC
  // =====================================================

  Widget _buildMeterInputs({
    required TextEditingController previousController,
    required TextEditingController currentController,
    required TextEditingController priceController,
    required String unit,
    required int amount,
    required double used,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  controller: previousController,
                  label: 'Chỉ số cũ',
                  allowDecimal: true,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberField(
                  controller: currentController,
                  label: 'Chỉ số mới',
                  allowDecimal: true,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _buildNumberField(
            controller: priceController,
            label: 'Đơn giá (đ/$unit)',
            onChanged: (_) => setState(() {}),
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F7F5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                _buildInformationRow(
                  'Sử dụng',
                  '${used.toStringAsFixed(used % 1 == 0 ? 0 : 2)} $unit',
                ),
                _buildInformationRow('Thành tiền', _formatCurrency(amount)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // DỊCH VỤ
  // =====================================================

  Widget _buildServiceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSectionTitle(
                'Dịch vụ',
                Icons.miscellaneous_services_outlined,
              ),
            ),
            TextButton.icon(
              onPressed: _addService,
              icon: const Icon(Icons.add),
              label: const Text('Thêm'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF28A879),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        if (_services.isEmpty)
          _buildNotice('Chưa có dịch vụ nào được thêm.')
        else
          ..._services.asMap().entries.map((entry) {
            final index = entry.key;
            final service = entry.value;

            return _buildServiceItem(index, service);
          }),

        const SizedBox(height: 8),

        _buildAmountRow('Tổng tiền dịch vụ', _serviceAmount),
      ],
    );
  }

  Widget _buildServiceItem(int index, _ServiceInput service) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: service.nameController,
                  onChanged: (_) => setState(() {}),
                  decoration: _inputDecoration('Tên dịch vụ'),
                ),
              ),
              IconButton(
                onPressed: () => _removeService(index),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  controller: service.quantityController,
                  label: 'Số lượng',
                  allowDecimal: true,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildNumberField(
                  controller: service.priceController,
                  label: 'Đơn giá',
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Thành tiền: ${_formatCurrency(service.amount)}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF173F35),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // KHOẢN PHÁT SINH
  // =====================================================

  Widget _buildOtherSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Khoản phát sinh', Icons.add_card_outlined),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              TextField(
                controller: _otherDescriptionController,
                decoration: _inputDecoration('Nội dung khoản phát sinh'),
              ),
              const SizedBox(height: 12),
              _buildNumberField(
                controller: _otherAmountController,
                label: 'Số tiền',
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =====================================================
  // GHI CHÚ
  // =====================================================

  Widget _buildNoteSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Ghi chú', Icons.notes_outlined),
        const SizedBox(height: 12),
        TextField(
          controller: _noteController,
          maxLines: 3,
          decoration: _inputDecoration('Nhập ghi chú cho hóa đơn...'),
        ),
      ],
    );
  }

  // =====================================================
  // TỔNG TIỀN
  // =====================================================

  Widget _buildTotalSection(ContractModel? contract) {
    final total = _calculateTotal(contract);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF173F35),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          _buildTotalRow('Tiền phòng', contract?.monthlyRent ?? 0),
          _buildTotalRow('Tiền điện', _electricityAmount),
          _buildTotalRow('Tiền nước', _waterAmount),
          _buildTotalRow('Dịch vụ', _serviceAmount),
          _buildTotalRow('Phát sinh', _otherAmount),
          const Divider(color: Colors.white30, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TỔNG CỘNG',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _formatCurrency(total),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(String title, int amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          Text(
            _formatCurrency(amount),
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // NÚT TẠO HÓA ĐƠN
  // =====================================================

  Widget _buildSubmitButton(ContractModel? contract) {
    return AnimatedBuilder(
      animation: _invoiceViewModel,
      builder: (context, child) {
        return SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _invoiceViewModel.isSaving
                ? null
                : () => _submit(contract),
            icon: _invoiceViewModel.isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              _invoiceViewModel.isSaving
                  ? 'Đang tạo hóa đơn...'
                  : 'Tạo hóa đơn',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF173F35),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // THÀNH PHẦN GIAO DIỆN DÙNG CHUNG
  // =====================================================

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF28A879), size: 21),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF173F35),
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildNumberField({
    required TextEditingController controller,
    required String label,
    bool allowDecimal = false,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      onChanged: onChanged,
      decoration: _inputDecoration(label),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Vui lòng nhập số liệu.';
        }

        final number = allowDecimal
            ? double.tryParse(value.trim().replaceAll(',', '.'))
            : int.tryParse(value.trim());

        if (number == null || number < 0) {
          return 'Giá trị không hợp lệ.';
        }

        return null;
      },
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF28A879), width: 1.5),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.grey.shade200),
    );
  }

  Widget _buildNotice(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4DF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Color(0xFF93651C), fontSize: 12),
      ),
    );
  }

  Widget _buildAmountRow(String title, int amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(
          _formatCurrency(amount),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF173F35),
          ),
        ),
      ],
    );
  }
}

// =======================================================
// MODEL TẠM CHO DÒNG NHẬP DỊCH VỤ TRÊN FORM
// =======================================================

class _ServiceInput {
  final TextEditingController nameController = TextEditingController();

  final TextEditingController quantityController = TextEditingController(
    text: '1',
  );

  final TextEditingController priceController = TextEditingController(
    text: '0',
  );

  int get amount {
    final quantity =
        double.tryParse(quantityController.text.trim().replaceAll(',', '.')) ??
        0;

    final price = int.tryParse(priceController.text.trim()) ?? 0;

    return (quantity * price).round();
  }

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    priceController.dispose();
  }
}
