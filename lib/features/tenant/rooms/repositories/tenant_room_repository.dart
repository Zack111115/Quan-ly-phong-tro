import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:roomease/features/owner/rooms/models/room_model.dart';

/// Repository để Tenant duyệt các phòng công khai của mọi Owner.
class TenantRoomRepository {
  final FirebaseFirestore _firestore;

  TenantRoomRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _firestore.collection('rooms');

  // Theo dõi phòng trống + công khai (filter isPublic ở Dart để tránh composite index).
  Stream<List<RoomModel>> watchPublicRooms() {
    return _rooms.where('status', isEqualTo: 'available').snapshots().map((
      snapshot,
    ) {
      final rooms = snapshot.docs
          .map((doc) => RoomModel.fromMap(doc.id, doc.data()))
          .where((room) => room.isPublic)
          .toList();

      rooms.sort((a, b) {
        final nameA = a.propertyName.toLowerCase();
        final nameB = b.propertyName.toLowerCase();
        return nameA.compareTo(nameB);
      });

      return rooms;
    });
  }

  // Lấy chi tiết một phòng theo ID (dùng xem chi tiết).
  Future<RoomModel?> getRoomById(String roomId) async {
    final doc = await _rooms.doc(roomId).get();

    if (!doc.exists) {
      return null;
    }

    return RoomModel.fromMap(doc.id, doc.data()!);
  }
}
