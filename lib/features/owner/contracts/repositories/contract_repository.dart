import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/owner/contracts/models/contract_model.dart';

class ContractRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ContractRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _contracts =>
      _firestore.collection('contracts');

  String get _ownerId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Bạn cần đăng nhập lại.');
    }

    return user.uid;
  }

  // =====================================================
  // THEO DÕI DANH SÁCH HỢP ĐỒNG
  // =====================================================

  Stream<List<ContractModel>> watchMyContracts() {
    final ownerId = _ownerId;

    return _contracts.where('ownerId', isEqualTo: ownerId).snapshots().map((
      snapshot,
    ) {
      final contracts = snapshot.docs
          .map((doc) => ContractModel.fromMap(doc.id, doc.data()))
          .toList();

      contracts.sort((a, b) => b.startDate.compareTo(a.startDate));

      return contracts;
    });
  }

  // =====================================================
  // LẤY CHI TIẾT HỢP ĐỒNG
  // =====================================================

  Future<ContractModel?> getContractById(String contractId) async {
    final document = await _contracts.doc(contractId).get();

    if (!document.exists) return null;

    final data = document.data();

    if (data == null || data['ownerId'] != _ownerId) {
      throw Exception('Bạn không có quyền xem hợp đồng này.');
    }

    return ContractModel.fromMap(document.id, data);
  }

  // =====================================================
  // TẠO HỢP ĐỒNG
  // =====================================================

  Future<String> addContract(ContractModel contract) async {
    final ownerId = _ownerId;

    if (contract.propertyId.isEmpty) {
      throw Exception('Vui lòng chọn nhà trọ.');
    }

    if (contract.roomId.isEmpty) {
      throw Exception('Vui lòng chọn phòng.');
    }

    if (contract.tenantIds.isEmpty) {
      throw Exception('Vui lòng chọn ít nhất một người thuê.');
    }

    if (contract.tenantIds.length > 5) {
      throw Exception('Mỗi hợp đồng tối đa 5 người thuê.');
    }

    if (contract.tenantIds.toSet().length != contract.tenantIds.length) {
      throw Exception('Danh sách người thuê bị trùng.');
    }

    if (!contract.endDate.isAfter(contract.startDate)) {
      throw Exception('Ngày kết thúc phải sau ngày bắt đầu.');
    }

    if (contract.monthlyRent < 0 || contract.deposit < 0) {
      throw Exception('Tiền thuê và tiền cọc không hợp lệ.');
    }

    if (contract.paymentDay < 1 || contract.paymentDay > 28) {
      throw Exception('Ngày thanh toán phải từ 1 đến 28.');
    }

    final contractReference = _contracts.doc();

    final propertyReference = _firestore
        .collection('properties')
        .doc(contract.propertyId);

    final roomReference = _firestore.collection('rooms').doc(contract.roomId);

    final tenantReferences = contract.tenantIds
        .toSet()
        .map((id) => _firestore.collection('tenants').doc(id))
        .toList();

    await _firestore.runTransaction((transaction) async {
      // Đọc tất cả dữ liệu trước khi ghi.
      final propertySnapshot = await transaction.get(propertyReference);
      final roomSnapshot = await transaction.get(roomReference);

      if (!propertySnapshot.exists) {
        throw Exception('Nhà trọ không tồn tại.');
      }

      if (!roomSnapshot.exists) {
        throw Exception('Phòng không tồn tại.');
      }

      final propertyData = propertySnapshot.data();
      final roomData = roomSnapshot.data();

      if (propertyData == null || propertyData['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền quản lý nhà trọ này.');
      }

      if (roomData == null ||
          roomData['ownerId'] != ownerId ||
          roomData['propertyId'] != contract.propertyId) {
        throw Exception('Phòng không thuộc nhà trọ đã chọn.');
      }

      if (roomData['status'] != 'available') {
        throw Exception('Phòng không còn trống để tạo hợp đồng.');
      }

      // Marker này giúp ngăn hai hợp đồng cùng chiếm một phòng.
      final activeContractId = roomData['activeContractId'];

      if (activeContractId != null && activeContractId.toString().isNotEmpty) {
        throw Exception('Phòng đã có hợp đồng đang hiệu lực.');
      }

      final tenantNames = <String>[];
      final tenantUserIds = <String>[];

      for (final tenantReference in tenantReferences) {
        final tenantSnapshot = await transaction.get(tenantReference);

        if (!tenantSnapshot.exists) {
          throw Exception('Một người thuê được chọn không tồn tại.');
        }

        final tenantData = tenantSnapshot.data();

        if (tenantData == null ||
            tenantData['ownerId'] != ownerId ||
            tenantData['propertyId'] != contract.propertyId) {
          throw Exception('Người thuê không thuộc nhà trọ đã chọn.');
        }

        if (tenantData['status'] != 'active') {
          throw Exception(
            'Không thể chọn hồ sơ người thuê đã ngừng hoạt động.',
          );
        }

        final assignedRoomId = tenantData['roomId'] as String?;
        if (assignedRoomId != null &&
            assignedRoomId.isNotEmpty &&
            assignedRoomId != contract.roomId) {
          throw Exception(
            'Người thuê đã được gán vào phòng khác trong nhà trọ.',
          );
        }

        tenantNames.add(tenantData['fullName'] as String? ?? '');

        final linkedUserId = tenantData['userId'];
        if (linkedUserId is String && linkedUserId.trim().isNotEmpty) {
          if (!tenantUserIds.contains(linkedUserId)) {
            tenantUserIds.add(linkedUserId);
          }
        }
      }

      final propertyName = propertyData['name'] as String? ?? '';

      final roomName =
          roomData['name'] as String? ?? roomData['roomCode'] as String? ?? '';

      final finalContract = contract.copyWith(
        id: contractReference.id,
        ownerId: ownerId,
        propertyName: propertyName,
        roomName: roomName,
        tenantNames: tenantNames,
        tenantUserIds: tenantUserIds,
        status: ContractStatus.active,
      );

      final currentOccupiedRooms =
          (propertyData['occupiedRooms'] as num?)?.toInt() ?? 0;

      // Ghi hợp đồng.
      transaction.set(contractReference, finalContract.toCreateMap());

      // Đánh dấu phòng đã được hợp đồng chiếm dụng.
      transaction.update(roomReference, {
        'status': 'occupied',
        'activeContractId': contractReference.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Đồng bộ số phòng đang thuê.
      transaction.update(propertyReference, {
        'occupiedRooms': currentOccupiedRooms + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return contractReference.id;
  }

  // =====================================================
  // CẬP NHẬT HỢP ĐỒNG
  // Chỉ cập nhật thông tin tài chính, ngày tháng và ghi chú.
  // Không thay đổi nhà trọ, phòng và người thuê tại đây.
  // =====================================================

  Future<void> updateContract(ContractModel contract) async {
    final ownerId = _ownerId;

    if (contract.id.isEmpty) {
      throw Exception('ID hợp đồng không hợp lệ.');
    }

    if (!contract.endDate.isAfter(contract.startDate)) {
      throw Exception('Ngày kết thúc phải sau ngày bắt đầu.');
    }

    if (contract.monthlyRent < 0 || contract.deposit < 0) {
      throw Exception('Tiền thuê và tiền cọc không hợp lệ.');
    }

    if (contract.paymentDay < 1 || contract.paymentDay > 28) {
      throw Exception('Ngày thanh toán phải từ 1 đến 28.');
    }

    final reference = _contracts.doc(contract.id);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        throw Exception('Hợp đồng không tồn tại.');
      }

      final data = snapshot.data();

      if (data == null || data['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền chỉnh sửa hợp đồng này.');
      }

      if (data['status'] == 'terminated') {
        throw Exception('Không thể sửa hợp đồng đã chấm dứt.');
      }

      transaction.update(reference, contract.toUpdateMap());
    });
  }

  // =====================================================
  // CHẤM DỨT HỢP ĐỒNG
  // =====================================================

  Future<void> terminateContract(String contractId) async {
    final ownerId = _ownerId;

    if (contractId.trim().isEmpty) {
      throw Exception('ID hợp đồng không hợp lệ.');
    }

    final contractReference = _contracts.doc(contractId);

    await _firestore.runTransaction((transaction) async {
      final contractSnapshot = await transaction.get(contractReference);

      if (!contractSnapshot.exists) {
        throw Exception('Hợp đồng không tồn tại.');
      }

      final contractData = contractSnapshot.data();

      if (contractData == null || contractData['ownerId'] != ownerId) {
        throw Exception('Bạn không có quyền chấm dứt hợp đồng này.');
      }

      if (contractData['status'] == 'terminated') {
        throw Exception('Hợp đồng đã được chấm dứt trước đó.');
      }

      final roomId = contractData['roomId'] as String? ?? '';
      final propertyId = contractData['propertyId'] as String? ?? '';

      final roomReference = _firestore.collection('rooms').doc(roomId);

      final propertyReference = _firestore
          .collection('properties')
          .doc(propertyId);

      final roomSnapshot = await transaction.get(roomReference);
      final propertySnapshot = await transaction.get(propertyReference);

      final roomData = roomSnapshot.data();
      final propertyData = propertySnapshot.data();

      // Chỉ giải phóng phòng nếu phòng đang được chiếm
      // bởi đúng hợp đồng này.
      final shouldReleaseRoom =
          roomSnapshot.exists &&
          roomData != null &&
          roomData['ownerId'] == ownerId &&
          roomData['activeContractId'] == contractId;

      transaction.update(contractReference, {
        'status': 'terminated',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (shouldReleaseRoom) {
        if (roomData['status'] != 'maintenance') {
          transaction.update(roomReference, {
            'status': 'available',
            'activeContractId': FieldValue.delete(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.update(roomReference, {
            'activeContractId': FieldValue.delete(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        if (propertySnapshot.exists && propertyData != null) {
          final occupiedRooms =
              (propertyData['occupiedRooms'] as num?)?.toInt() ?? 0;

          transaction.update(propertyReference, {
            'occupiedRooms': occupiedRooms > 0 ? occupiedRooms - 1 : 0,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    });
  }
}
