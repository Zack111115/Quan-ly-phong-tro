import 'package:cloud_firestore/cloud_firestore.dart';

class RoomModel {
  final String id;
  final String ownerId;
  final String propertyId;
  final String roomCode;
  final String name;
  final int floor;
  final double area;
  final int rentPrice;
  final String status;
  final String description;
  final List<String> imageUrls;
  final List<String> amenities;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Phòng được công khai cho Tenant duyệt (không chỉ Owner xem).
  final bool isPublic;

  /// Tên nhà trọ (để tiện hiển thị/lọc khi Tenant duyệt, denormalized từ properties).
  final String propertyName;

  /// Địa chỉ nhà trọ (để tiện hiển thị/lọc khu vực khi Tenant duyệt, denormalized từ properties).
  final String propertyAddress;

  const RoomModel({
    required this.id,
    required this.ownerId,
    required this.propertyId,
    required this.roomCode,
    required this.name,
    required this.floor,
    required this.area,
    required this.rentPrice,
    required this.status,
    this.description = '',
    this.imageUrls = const [],
    this.amenities = const [],
    this.isPublic = false,
    this.propertyName = '',
    this.propertyAddress = '',
    this.createdAt,
    this.updatedAt,
  });

  factory RoomModel.fromMap(String id, Map<String, dynamic> map) {
    return RoomModel(
      id: id,
      ownerId: map['ownerId'] ?? '',
      propertyId: map['propertyId'] ?? '',
      roomCode: map['roomCode'] ?? '',
      name: map['name'] ?? '',
      floor: (map['floor'] as num?)?.toInt() ?? 1,
      area: (map['area'] as num?)?.toDouble() ?? 0,
      rentPrice: (map['rentPrice'] as num?)?.toInt() ?? 0,
      status: map['status'] ?? 'available',
      description: map['description'] ?? '',
      imageUrls: List<String>.from(map['imageUrls'] ?? const []),
      amenities: List<String>.from(map['amenities'] ?? const []),
      isPublic: map['isPublic'] == true,
      propertyName: map['propertyName'] ?? '',
      propertyAddress: map['propertyAddress'] ?? '',
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'ownerId': ownerId,
      'propertyId': propertyId,
      'roomCode': roomCode.trim().toUpperCase(),
      'name': name.trim(),
      'floor': floor,
      'area': area,
      'rentPrice': rentPrice,
      'status': 'available',
      'description': description.trim(),
      'imageUrls': imageUrls,
      'amenities': amenities,
      'isPublic': isPublic,
      'propertyName': propertyName.trim(),
      'propertyAddress': propertyAddress.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'roomCode': roomCode.trim().toUpperCase(),
      'name': name.trim(),
      'floor': floor,
      'area': area,
      'rentPrice': rentPrice,
      'status': status,
      'description': description.trim(),
      'imageUrls': imageUrls,
      'amenities': amenities,
      'isPublic': isPublic,
      'propertyName': propertyName.trim(),
      'propertyAddress': propertyAddress.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }

  bool get isAvailable => status == 'available';

  bool get isOccupied => status == 'occupied';

  bool get isMaintenance => status == 'maintenance';

  RoomModel copyWith({
    String? id,
    String? ownerId,
    String? propertyId,
    String? roomCode,
    String? name,
    int? floor,
    double? area,
    int? rentPrice,
    String? status,
    String? description,
    List<String>? imageUrls,
    List<String>? amenities,
    bool? isPublic,
    String? propertyName,
    String? propertyAddress,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RoomModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      propertyId: propertyId ?? this.propertyId,
      roomCode: roomCode ?? this.roomCode,
      name: name ?? this.name,
      floor: floor ?? this.floor,
      area: area ?? this.area,
      rentPrice: rentPrice ?? this.rentPrice,
      status: status ?? this.status,
      description: description ?? this.description,
      imageUrls: imageUrls ?? this.imageUrls,
      amenities: amenities ?? this.amenities,
      isPublic: isPublic ?? this.isPublic,
      propertyName: propertyName ?? this.propertyName,
      propertyAddress: propertyAddress ?? this.propertyAddress,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
