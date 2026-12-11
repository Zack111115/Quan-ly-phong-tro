import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'property_service_model.dart';

class PropertyServiceRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  PropertyServiceRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _services =>
      _firestore.collection('propertyServices');

  Stream<List<PropertyServiceModel>> watchPropertyServices(String propertyId) {
    return _services.where('propertyId', isEqualTo: propertyId).snapshots().map(
      (snapshot) {
        final services = snapshot.docs
            .map((doc) => PropertyServiceModel.fromMap(doc.id, doc.data()))
            .where((service) => service.isActive)
            .toList();
        services.sort((a, b) => a.name.compareTo(b.name));
        return services;
      },
    );
  }

  Future<void> addService({
    required String propertyId,
    required String name,
    required int unitPrice,
    required String unit,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Bạn chưa đăng nhập.');
    if (name.trim().isEmpty) throw Exception('Vui lòng nhập tên dịch vụ.');
    if (unitPrice < 0) throw Exception('Đơn giá không hợp lệ.');

    await _services.add(
      PropertyServiceModel(
        id: '',
        ownerId: user.uid,
        propertyId: propertyId,
        name: name,
        unitPrice: unitPrice,
        unit: unit,
      ).toMap(),
    );
  }

  Future<void> updateService({
    required PropertyServiceModel service,
    required String name,
    required int unitPrice,
    required String unit,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Bạn chưa đăng nhập.');
    if (service.ownerId != user.uid) {
      throw Exception('Bạn không có quyền sửa dịch vụ này.');
    }

    await _services.doc(service.id).update({
      'name': name.trim(),
      'unitPrice': unitPrice,
      'unit': unit.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deactivateService(PropertyServiceModel service) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Bạn chưa đăng nhập.');
    if (service.ownerId != user.uid) {
      throw Exception('Bạn không có quyền ngừng dịch vụ này.');
    }

    await _services.doc(service.id).update({
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
