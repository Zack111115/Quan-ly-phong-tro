import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/tenant/contracts/models/tenant_contract_detail_model.dart';
import 'package:roomease/features/tenant/shared/tenant_firestore_helper.dart';

class TenantContractRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TenantContractRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  /// Theo dõi danh sách hợp đồng của người thuê đang đăng nhập.
  Stream<List<ContractModel>> watchMyContracts() {
    return TenantFirestoreHelper.watchByLinkedTenantIds<ContractModel>(
      firestore: _firestore,
      auth: _auth,
      collectionName: 'contracts',
      fromMap: ContractModel.fromMap,
      sortBy: (a, b) {
        // Ưu tiên hợp đồng còn hiệu lực lên đầu, sau đó sắp theo ngày bắt đầu mới nhất.
        final aLive =
            a.displayStatus != ContractStatus.terminated &&
            a.displayStatus != ContractStatus.expired;
        final bLive =
            b.displayStatus != ContractStatus.terminated &&
            b.displayStatus != ContractStatus.expired;
        if (aLive != bLive) return aLive ? -1 : 1;
        return b.startDate.compareTo(a.startDate);
      },
    );
  }

  /// Tải thêm thông tin phòng, nhà trọ và chủ trọ cho một hợp đồng.
  Future<TenantContractDetailModel> loadContractDetail(
    ContractModel contract,
  ) async {
    final results = await Future.wait<Map<String, dynamic>?>([
      contract.roomId.isNotEmpty
          ? TenantFirestoreHelper.readDocSafely(
              _firestore.collection('rooms').doc(contract.roomId),
            )
          : Future.value(null),
      contract.propertyId.isNotEmpty
          ? TenantFirestoreHelper.readDocSafely(
              _firestore.collection('properties').doc(contract.propertyId),
            )
          : Future.value(null),
      contract.ownerId.isNotEmpty
          ? TenantFirestoreHelper.readDocSafely(
              _firestore.collection('users').doc(contract.ownerId),
            )
          : Future.value(null),
    ]);

    final roomData = results[0];
    final propertyData = results[1];
    final ownerData = results[2];

    return TenantContractDetailModel(
      contract: contract,
      room: roomData != null
          ? RoomModel.fromMap(contract.roomId, roomData)
          : null,
      property: propertyData != null
          ? PropertyModel.fromMap(contract.propertyId, propertyData)
          : null,
      ownerName: ownerData?['fullName'] as String? ?? '',
      ownerPhone: ownerData?['phone'] as String? ?? '',
      ownerEmail: ownerData?['email'] as String? ?? '',
    );
  }
}
