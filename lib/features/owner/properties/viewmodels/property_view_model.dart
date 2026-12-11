import 'package:flutter/foundation.dart';

import '../models/property_model.dart';
import '../repositories/property_repository.dart';

class PropertyViewModel extends ChangeNotifier {
  final PropertyRepository _repository;

  bool _isSaving = false;
  bool _isDisposed = false;

  PropertyViewModel({PropertyRepository? repository})
    : _repository = repository ?? PropertyRepository();

  bool get isSaving => _isSaving;

  // Theo dõi danh sách nhà trọ.
  Stream<List<PropertyModel>> watchMyProperties() {
    return _repository.watchMyProperties();
  }

  // Thêm nhà trọ.
  Future<void> addProperty({
    required String name,
    required String address,
    required int totalRooms,
    required int referenceRent,
    String bankName = '',
    String bankAccountName = '',
    String bankAccountNumber = '',
  }) async {
    await _execute(() async {
      await _repository.addProperty(
        name: name,
        address: address,
        totalRooms: totalRooms,
        referenceRent: referenceRent,
        bankName: bankName,
        bankAccountName: bankAccountName,
        bankAccountNumber: bankAccountNumber,
      );
    });
  }

  // Cập nhật nhà trọ.
  Future<void> updateProperty({
    required PropertyModel property,
    required String name,
    required String address,
    required int totalRooms,
    required int referenceRent,
    String bankName = '',
    String bankAccountName = '',
    String bankAccountNumber = '',
  }) async {
    await _execute(() async {
      await _repository.updateProperty(
        property: property,
        name: name,
        address: address,
        totalRooms: totalRooms,
        referenceRent: referenceRent,
        bankName: bankName,
        bankAccountName: bankAccountName,
        bankAccountNumber: bankAccountNumber,
      );
    });
  }

  // Xóa nhà trọ.
  Future<void> deleteProperty(PropertyModel property) async {
    await _execute(() async {
      await _repository.deleteProperty(property.id);
    });
  }

  // Quản lý trạng thái thao tác.
  Future<void> _execute(Future<void> Function() action) async {
    if (_isDisposed) {
      throw StateError('PropertyViewModel đã được giải phóng.');
    }

    if (_isSaving) {
      throw StateError('Một thao tác khác đang được thực hiện.');
    }

    _isSaving = true;
    notifyListeners();

    try {
      await action();
    } finally {
      _isSaving = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
