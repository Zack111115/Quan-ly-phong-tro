import 'package:roomease/features/auth/models/user_model.dart';
import 'package:roomease/features/owner/tenants/models/tenant_model.dart';

class TenantProfileModel {
  final UserModel user;
  final TenantModel? linkedTenant;
  final String propertyName;
  final String roomName;

  const TenantProfileModel({
    required this.user,
    this.linkedTenant,
    this.propertyName = '',
    this.roomName = '',
  });

  bool get isLinked => linkedTenant != null;
}
