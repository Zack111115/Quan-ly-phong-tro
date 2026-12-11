import 'package:cloud_firestore/cloud_firestore.dart';

class PropertyServiceModel {
  final String id;
  final String ownerId;
  final String propertyId;
  final String name;
  final int unitPrice;
  final String unit;
  final bool isActive;

  const PropertyServiceModel({
    required this.id,
    required this.ownerId,
    required this.propertyId,
    required this.name,
    required this.unitPrice,
    this.unit = 'tháng',
    this.isActive = true,
  });

  factory PropertyServiceModel.fromMap(String id, Map<String, dynamic> data) {
    return PropertyServiceModel(
      id: id,
      ownerId: data['ownerId'] as String? ?? '',
      propertyId: data['propertyId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      unitPrice: (data['unitPrice'] as num?)?.toInt() ?? 0,
      unit: data['unit'] as String? ?? 'tháng',
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'propertyId': propertyId,
      'name': name.trim(),
      'unitPrice': unitPrice,
      'unit': unit.trim(),
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
