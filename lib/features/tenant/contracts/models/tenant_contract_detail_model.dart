import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';

/// Thông tin mở rộng của hợp đồng hiển thị cho Người thuê
/// (gồm phòng, nhà trọ và thông tin liên hệ chủ trọ nếu đọc được).
class TenantContractDetailModel {
  final ContractModel contract;
  final RoomModel? room;
  final PropertyModel? property;
  final String ownerName;
  final String ownerPhone;
  final String ownerEmail;

  const TenantContractDetailModel({
    required this.contract,
    this.room,
    this.property,
    this.ownerName = '',
    this.ownerPhone = '',
    this.ownerEmail = '',
  });
}
