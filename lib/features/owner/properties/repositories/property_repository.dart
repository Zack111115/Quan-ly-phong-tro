import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/owner/properties/models/property_model.dart';

class PropertyRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  PropertyRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _properties =>
      _firestore.collection('properties');

  String get _ownerId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Bạn cần đăng nhập để thực hiện thao tác.');
    }

    return user.uid;
  }

  // Theo dõi danh sách nhà trọ.
  Stream<List<PropertyModel>> watchMyProperties() {
    return _properties.where('ownerId', isEqualTo: _ownerId).snapshots().map((
      snapshot,
    ) {
      final properties = snapshot.docs.map((document) {
        return PropertyModel.fromMap(document.id, document.data());
      }).toList();

      properties.sort((a, b) {
        return b.createdAt.compareTo(a.createdAt);
      });

      return properties;
    });
  }

  // Lấy thông tin một nhà trọ.
  Future<PropertyModel?> getPropertyById(String propertyId) async {
    final document = await _properties.doc(propertyId).get();

    if (!document.exists) {
      return null;
    }

    final data = document.data();

    if (data == null || data['ownerId'] != _ownerId) {
      return null;
    }

    return PropertyModel.fromMap(document.id, data);
  }

  // Thêm nhà trọ.
  Future<String> addProperty({
    required String name,
    required String address,
    required int totalRooms,
    required int referenceRent,
    String bankName = '',
    String bankAccountName = '',
    String bankAccountNumber = '',
  }) async {
    if (name.trim().isEmpty) {
      throw Exception('Vui lòng nhập tên nhà trọ.');
    }

    if (address.trim().isEmpty) {
      throw Exception('Vui lòng nhập địa chỉ.');
    }

    if (totalRooms <= 0) {
      throw Exception('Tổng số phòng phải lớn hơn 0.');
    }

    if (referenceRent < 0) {
      throw Exception('Giá thuê không hợp lệ.');
    }

    final property = PropertyModel(
      id: '',
      ownerId: _ownerId,
      name: name.trim(),
      address: address.trim(),
      totalRooms: totalRooms,
      occupiedRooms: 0,
      referenceRent: referenceRent,
      bankName: bankName,
      bankAccountName: bankAccountName,
      bankAccountNumber: bankAccountNumber,
    );

    final document = await _properties.add(property.toCreateMap());

    return document.id;
  }

  /// Kiểm tra tổng số phòng hợp lệ khi cập nhật nhà trọ.
  static void validateTotalRooms({
    required int totalRooms,
    required int occupiedRooms,
    required int existingRoomCount,
  }) {
    if (totalRooms <= 0) {
      throw Exception('Tổng số phòng phải lớn hơn 0.');
    }

    if (totalRooms < occupiedRooms) {
      throw Exception('Không thể ít hơn số phòng đang thuê.');
    }

    if (totalRooms < existingRoomCount) {
      throw Exception(
        'Tổng số phòng không thể ít hơn số phòng đã tạo ($existingRoomCount phòng).',
      );
    }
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
    if (property.ownerId != _ownerId) {
      throw Exception('Bạn không có quyền chỉnh sửa nhà trọ này.');
    }

    if (name.trim().isEmpty) {
      throw Exception('Vui lòng nhập tên nhà trọ.');
    }

    if (address.trim().isEmpty) {
      throw Exception('Vui lòng nhập địa chỉ.');
    }

    final existingRoomsSnapshot = await _firestore
        .collection('rooms')
        .where('ownerId', isEqualTo: _ownerId)
        .where('propertyId', isEqualTo: property.id)
        .get();

    validateTotalRooms(
      totalRooms: totalRooms,
      occupiedRooms: property.occupiedRooms,
      existingRoomCount: existingRoomsSnapshot.docs.length,
    );

    if (referenceRent < 0) {
      throw Exception('Giá thuê không hợp lệ.');
    }

    final document = await _properties.doc(property.id).get();

    if (!document.exists) {
      throw Exception('Nhà trọ không tồn tại.');
    }

    final data = document.data();

    if (data == null || data['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền chỉnh sửa nhà trọ này.');
    }

    final updatedProperty = PropertyModel(
      id: property.id,
      ownerId: property.ownerId,
      name: name.trim(),
      address: address.trim(),
      totalRooms: totalRooms,
      occupiedRooms: property.occupiedRooms,
      referenceRent: referenceRent,
      bankName: bankName,
      bankAccountName: bankAccountName,
      bankAccountNumber: bankAccountNumber,
      createdAt: property.createdAt,
      updatedAt: DateTime.now(),
    );

    await _properties.doc(property.id).update(updatedProperty.toUpdateMap());
  }

  // Xóa nhà trọ.
  Future<void> deleteProperty(String propertyId) async {
    final document = await _properties.doc(propertyId).get();

    if (!document.exists) {
      throw Exception('Nhà trọ không tồn tại.');
    }

    final data = document.data();

    if (data == null || data['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền xóa nhà trọ này.');
    }

    final roomSnapshot = await _firestore
        .collection('rooms')
        .where('propertyId', isEqualTo: propertyId)
        .limit(1)
        .get();
    if (roomSnapshot.docs.isNotEmpty ||
        ((data['occupiedRooms'] as num?)?.toInt() ?? 0) > 0) {
      throw Exception(
        'Không thể xóa nhà trọ còn phòng. Hãy xóa các phòng trống trước.',
      );
    }

    if (((data['totalRooms'] as num?)?.toInt() ?? 0) > 0) {
      await _properties.doc(propertyId).update({
        'totalRooms': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await _properties.doc(propertyId).delete();
  }
}
