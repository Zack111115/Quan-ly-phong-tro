import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/room_model.dart';

class RoomRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  RoomRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  // Collection phòng.
  CollectionReference<Map<String, dynamic>> get _rooms =>
      _firestore.collection('rooms');

  // Lấy UID Owner đang đăng nhập.
  String get _ownerId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Bạn chưa đăng nhập.');
    }

    return user.uid;
  }

  // =====================================================
  // 1. KIỂM TRA NHÀ TRỌ
  // =====================================================

  /// Lấy dữ liệu nhà trọ và xác nhận Ownership. Ném Exception nếu không hợp lệ.
  Future<Map<String, dynamic>> _loadProperty(String propertyId) async {
    if (propertyId.trim().isEmpty) {
      throw Exception('Vui lòng chọn nhà trọ.');
    }

    final propertySnapshot = await _firestore
        .collection('properties')
        .doc(propertyId)
        .get();

    if (!propertySnapshot.exists) {
      throw Exception('Nhà trọ không tồn tại.');
    }

    final propertyData = propertySnapshot.data();

    if (propertyData == null || propertyData['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền quản lý nhà trọ này.');
    }

    return propertyData;
  }

  // =====================================================
  // 2. LẤY DANH SÁCH PHÒNG
  // =====================================================

  Stream<List<RoomModel>> watchRooms(String propertyId) {
    final ownerId = _ownerId;

    return _rooms
        .where('ownerId', isEqualTo: ownerId)
        .where('propertyId', isEqualTo: propertyId)
        .snapshots()
        .map((snapshot) {
          final rooms = snapshot.docs.map((doc) {
            return RoomModel.fromMap(doc.id, doc.data());
          }).toList();

          // Sắp xếp mã phòng tăng dần.
          rooms.sort((a, b) => a.roomCode.compareTo(b.roomCode));

          return rooms;
        });
  }

  // Theo dõi tất cả phòng trống (cho tenant duyệt).
  Stream<List<RoomModel>> watchAvailableRooms({String? ownerId}) {
    Query<Map<String, dynamic>> query =
        _rooms.where('status', isEqualTo: 'available');

    if (ownerId != null && ownerId.isNotEmpty) {
      query = query.where('ownerId', isEqualTo: ownerId);
    }

    return query.snapshots().map((snapshot) {
      final rooms = snapshot.docs.map((doc) {
        return RoomModel.fromMap(doc.id, doc.data());
      }).toList();

      rooms.sort((a, b) => a.roomCode.compareTo(b.roomCode));

      return rooms;
    });
  }

  // Theo dõi tất cả phòng công khai, trống (cho Tenant duyệt mọi Owner).
  Stream<List<RoomModel>> watchPublicRooms() {
    return _rooms
        .where('status', isEqualTo: 'available')
        .snapshots()
        .map((snapshot) {
          final rooms = snapshot.docs
              .map((doc) => RoomModel.fromMap(doc.id, doc.data()))
              .where((room) => room.isPublic)
              .toList();

          rooms.sort((a, b) => a.roomCode.compareTo(b.roomCode));

          return rooms;
        });
  }

  // =====================================================
  // 3. KIỂM TRA MÃ PHÒNG TRÙNG
  // =====================================================

  Future<bool> isRoomCodeExists({
    required String propertyId,
    required String roomCode,
    String? excludeRoomId,
  }) async {
    final ownerId = _ownerId;

    final normalizedRoomCode = roomCode.trim().toUpperCase();

    if (normalizedRoomCode.isEmpty) {
      return false;
    }

    final snapshot = await _rooms
        .where('ownerId', isEqualTo: ownerId)
        .where('propertyId', isEqualTo: propertyId)
        .where('roomCode', isEqualTo: normalizedRoomCode)
        .get();

    for (final doc in snapshot.docs) {
      if (doc.id != excludeRoomId) {
        return true;
      }
    }

    return false;
  }

  // =====================================================
  // 4. THÊM PHÒNG
  // =====================================================

  /// Kiểm tra giới hạn số lượng phòng tối đa của nhà trọ.
  static void validateRoomCapacity({
    required int currentRoomCount,
    required int totalRooms,
  }) {
    if (totalRooms <= 0) {
      throw Exception('Tổng số phòng của nhà trọ phải lớn hơn 0.');
    }

    if (currentRoomCount >= totalRooms) {
      throw Exception(
        'Nhà trọ đã đạt giới hạn tối đa $totalRooms phòng. Vui lòng tăng tổng số phòng của nhà trọ trước khi thêm phòng mới.',
      );
    }
  }

  /// Kiểm tra nhà trọ còn chỗ trống để tạo thêm phòng mới hay không.
  Future<void> validateCanAddRoom(String propertyId) async {
    final ownerId = _ownerId;
    final propertyData = await _loadProperty(propertyId);
    final totalRooms = (propertyData['totalRooms'] as num?)?.toInt() ?? 0;

    final existingRooms = await _rooms
        .where('ownerId', isEqualTo: ownerId)
        .where('propertyId', isEqualTo: propertyId)
        .get();

    validateRoomCapacity(
      currentRoomCount: existingRooms.docs.length,
      totalRooms: totalRooms,
    );
  }

  Future<String> addRoom(RoomModel room) async {
    final ownerId = _ownerId;

    // Kiểm tra dữ liệu đầu vào trước khi truy vấn Firestore.
    final roomCode = room.roomCode.trim().toUpperCase();

    if (roomCode.isEmpty) {
      throw Exception('Mã phòng không được để trống.');
    }

    if (room.name.trim().isEmpty) {
      throw Exception('Tên phòng không được để trống.');
    }

    if (room.floor < 1) {
      throw Exception('Tầng phải lớn hơn hoặc bằng 1.');
    }

    if (room.area <= 0) {
      throw Exception('Diện tích phải lớn hơn 0.');
    }

    if (room.rentPrice < 0) {
      throw Exception('Giá thuê không hợp lệ.');
    }

    if (room.propertyId.trim().isEmpty) {
      throw Exception('Vui lòng chọn nhà trọ.');
    }

    final propertyReference = _firestore
        .collection('properties')
        .doc(room.propertyId);
    final roomReference = _rooms.doc();

    await _firestore.runTransaction((transaction) async {
      final propertySnapshot = await transaction.get(propertyReference);

      if (!propertySnapshot.exists) {
        throw Exception('Nhà trọ không tồn tại.');
      }

      final propertyData = propertySnapshot.data();

      if (propertyData == null || propertyData['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền quản lý nhà trọ này.');
      }

      final existingRoomsSnapshot = await _rooms
          .where('ownerId', isEqualTo: ownerId)
          .where('propertyId', isEqualTo: room.propertyId)
          .get();

      final totalRooms = (propertyData['totalRooms'] as num?)?.toInt() ?? 0;
      validateRoomCapacity(
        currentRoomCount: existingRoomsSnapshot.docs.length,
        totalRooms: totalRooms,
      );

      final isDuplicate = existingRoomsSnapshot.docs.any((doc) {
        final existingCode = (doc.data()['roomCode'] as String? ?? '')
            .trim()
            .toUpperCase();
        return existingCode == roomCode;
      });

      if (isDuplicate) {
        throw Exception('Mã phòng $roomCode đã tồn tại trong nhà trọ này.');
      }

      final preparedRoom = room.copyWith(
        propertyName: (propertyData['name'] as String? ?? '').trim(),
        propertyAddress: (propertyData['address'] as String? ?? '').trim(),
      );

      final roomData = preparedRoom.toCreateMap();
      roomData['ownerId'] = ownerId;
      roomData['roomCode'] = roomCode;

      transaction.set(roomReference, roomData);
      // Chạm nhẹ updatedAt để tuần tự hóa các thao tác thêm phòng đồng thời.
      transaction.update(propertyReference, {
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return roomReference.id;
  }

  // =====================================================
  // 5. CẬP NHẬT PHÒNG
  // =====================================================

  Future<void> updateRoom(RoomModel room) async {
    final ownerId = _ownerId;

    if (room.id.trim().isEmpty) {
      throw Exception('Không tìm thấy ID phòng.');
    }

    // Kiểm tra nhà trọ và lấy thông tin denormalized.
    final propertyData = await _loadProperty(room.propertyId);

    room = room.copyWith(
      propertyName: (propertyData['name'] as String? ?? '').trim(),
      propertyAddress: (propertyData['address'] as String? ?? '').trim(),
    );

    final roomReference = _rooms.doc(room.id);

    final roomSnapshot = await roomReference.get();

    if (!roomSnapshot.exists) {
      throw Exception('Phòng không tồn tại.');
    }

    final existingData = roomSnapshot.data();

    if (existingData == null ||
        existingData['ownerId'] != ownerId ||
        existingData['propertyId'] != room.propertyId) {
      throw Exception('Bạn không có quyền sửa phòng này.');
    }

    final existingStatus = existingData['status'] as String?;

    if (existingStatus != 'available' &&
        existingStatus != 'occupied' &&
        existingStatus != 'maintenance') {
      throw Exception('Trạng thái phòng không hợp lệ.');
    }

    if (existingStatus == 'occupied' && room.status != 'occupied') {
      throw Exception(
        'Phòng đang có người thuê, vui lòng thanh lý hợp đồng trước khi đổi trạng thái.',
      );
    }

    if (existingStatus != 'occupied' &&
        room.status != 'available' &&
        room.status != 'maintenance') {
      throw Exception(
        'Chỉ có thể chuyển đổi giữa trạng thái Phòng trống và Đang bảo trì.',
      );
    }

    final activeContractId = existingData['activeContractId'];
    if (room.status == 'maintenance' &&
        activeContractId != null &&
        activeContractId.toString().isNotEmpty) {
      throw Exception('Phòng đang có hợp đồng hiệu lực, không thể bảo trì.');
    }

    final roomCode = room.roomCode.trim().toUpperCase();

    if (roomCode.isEmpty) {
      throw Exception('Mã phòng không được để trống.');
    }

    if (room.name.trim().isEmpty) {
      throw Exception('Tên phòng không được để trống.');
    }

    if (room.floor < 1) {
      throw Exception('Tầng phải lớn hơn hoặc bằng 1.');
    }

    if (room.area <= 0) {
      throw Exception('Diện tích phải lớn hơn 0.');
    }

    if (room.rentPrice < 0) {
      throw Exception('Giá thuê không hợp lệ.');
    }

    // Không cho trùng mã phòng trong cùng nhà trọ.
    final isDuplicate = await isRoomCodeExists(
      propertyId: room.propertyId,
      roomCode: roomCode,
      excludeRoomId: room.id,
    );

    if (isDuplicate) {
      throw Exception('Mã phòng $roomCode đã được sử dụng.');
    }

    final updateData = room.toUpdateMap();

    updateData['roomCode'] = roomCode;

    await roomReference.update(updateData);
  }

  // =====================================================
  // 5B. ĐỔI TRẠNG THÁI PHÒNG (PHÒNG TRỐNG <-> BẢO TRÌ)
  // =====================================================

  Future<void> updateRoomStatus({
    required String roomId,
    required String newStatus,
  }) async {
    final ownerId = _ownerId;

    if (roomId.trim().isEmpty) {
      throw Exception('Không tìm thấy ID phòng.');
    }

    if (newStatus != 'available' && newStatus != 'maintenance') {
      throw Exception(
        'Chỉ có thể chuyển đổi giữa trạng thái Phòng trống và Đang bảo trì.',
      );
    }

    final roomReference = _rooms.doc(roomId);
    final roomSnapshot = await roomReference.get();

    if (!roomSnapshot.exists) {
      throw Exception('Phòng không tồn tại.');
    }

    final existingData = roomSnapshot.data();

    if (existingData == null || existingData['ownerId'] != ownerId) {
      throw Exception('Bạn không có quyền cập nhật trạng thái phòng này.');
    }

    final existingStatus = existingData['status'] as String?;
    final activeContractId = existingData['activeContractId'];

    if (existingStatus == 'occupied' ||
        (activeContractId != null && activeContractId.toString().isNotEmpty)) {
      throw Exception(
        'Phòng đang có hợp đồng thuê, vui lòng thanh lý hợp đồng trước khi đổi trạng thái.',
      );
    }

    await roomReference.update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // =====================================================
  // 5C. BẬC/TẮT TRẠNG THÁI CÔNG KHAI PHÒNG
  // =====================================================

  Future<void> toggleRoomPublic({
    required String roomId,
    required bool isPublic,
  }) async {
    final ownerId = _ownerId;

    if (roomId.trim().isEmpty) {
      throw Exception('Không tìm thấy ID phòng.');
    }

    final roomReference = _rooms.doc(roomId);
    final roomSnapshot = await roomReference.get();

    if (!roomSnapshot.exists) {
      throw Exception('Phòng không tồn tại.');
    }

    final existingData = roomSnapshot.data();

    if (existingData == null || existingData['ownerId'] != ownerId) {
      throw Exception('Bạn không có quyền cập nhật phòng này.');
    }

    await roomReference.update({
      'isPublic': isPublic,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // =====================================================
  // 6. XÓA PHÒNG
  // =====================================================

  Future<void> deleteRoom(String roomId) async {
    final ownerId = _ownerId;

    if (roomId.trim().isEmpty) {
      throw Exception('ID phòng không hợp lệ.');
    }

    final roomReference = _rooms.doc(roomId);

    final roomSnapshot = await roomReference.get();

    if (!roomSnapshot.exists) {
      throw Exception('Phòng không tồn tại.');
    }

    final roomData = roomSnapshot.data();

    if (roomData == null || roomData['ownerId'] != ownerId) {
      throw Exception('Bạn không có quyền xóa phòng này.');
    }

    if (roomData['status'] != 'available') {
      throw Exception('Chỉ được xóa phòng đang trống.');
    }

    await roomReference.delete();
  }
}
