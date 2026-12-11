import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';

class TenantDashboardModel {
  final bool isLinked;

  final String firebaseUid;
  final String userEmail;

  final String tenantId;
  final String tenantName;
  final String ownerId;
  final String propertyName;
  final String propertyAddress;
  final String roomName;
  final int? roomFloor;
  final double? roomArea;
  final String roomDescription;

  final String ownerName;
  final String ownerPhone;
  final String ownerEmail;

  final int monthlyRent;
  final int totalContracts;
  final int unpaidInvoices;
  final int overdueInvoices;
  final int pendingPayments;
  final int outstandingDebt;

  final DateTime? contractEndDate;
  final ContractModel? activeContract;
  final List<InvoiceModel> recentInvoices;

  const TenantDashboardModel({
    this.isLinked = false,
    this.firebaseUid = '',
    this.userEmail = '',
    this.tenantId = '',
    this.tenantName = '',
    this.ownerId = '',
    this.propertyName = '',
    this.propertyAddress = '',
    this.roomName = '',
    this.roomFloor,
    this.roomArea,
    this.roomDescription = '',
    this.ownerName = '',
    this.ownerPhone = '',
    this.ownerEmail = '',
    this.monthlyRent = 0,
    this.totalContracts = 0,
    this.unpaidInvoices = 0,
    this.overdueInvoices = 0,
    this.pendingPayments = 0,
    this.outstandingDebt = 0,
    this.contractEndDate,
    this.activeContract,
    this.recentInvoices = const [],
  });

  bool get hasRoom => roomName.isNotEmpty;

  bool get hasContract => totalContracts > 0;

  bool get hasOutstandingDebt => outstandingDebt > 0;

  int get daysUntilContractEnd {
    if (contractEndDate == null) return -1;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endDate = DateTime(
      contractEndDate!.year,
      contractEndDate!.month,
      contractEndDate!.day,
    );

    return endDate.difference(today).inDays;
  }

  TenantDashboardModel copyWith({
    bool? isLinked,
    String? firebaseUid,
    String? userEmail,
    String? tenantId,
    String? tenantName,
    String? ownerId,
    String? propertyName,
    String? propertyAddress,
    String? roomName,
    int? roomFloor,
    double? roomArea,
    String? roomDescription,
    String? ownerName,
    String? ownerPhone,
    String? ownerEmail,
    int? monthlyRent,
    int? totalContracts,
    int? unpaidInvoices,
    int? overdueInvoices,
    int? pendingPayments,
    int? outstandingDebt,
    DateTime? contractEndDate,
    ContractModel? activeContract,
    List<InvoiceModel>? recentInvoices,
  }) {
    return TenantDashboardModel(
      isLinked: isLinked ?? this.isLinked,
      firebaseUid: firebaseUid ?? this.firebaseUid,
      userEmail: userEmail ?? this.userEmail,
      tenantId: tenantId ?? this.tenantId,
      tenantName: tenantName ?? this.tenantName,
      ownerId: ownerId ?? this.ownerId,
      propertyName: propertyName ?? this.propertyName,
      propertyAddress: propertyAddress ?? this.propertyAddress,
      roomName: roomName ?? this.roomName,
      roomFloor: roomFloor ?? this.roomFloor,
      roomArea: roomArea ?? this.roomArea,
      roomDescription: roomDescription ?? this.roomDescription,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      totalContracts: totalContracts ?? this.totalContracts,
      unpaidInvoices: unpaidInvoices ?? this.unpaidInvoices,
      overdueInvoices: overdueInvoices ?? this.overdueInvoices,
      pendingPayments: pendingPayments ?? this.pendingPayments,
      outstandingDebt: outstandingDebt ?? this.outstandingDebt,
      contractEndDate: contractEndDate ?? this.contractEndDate,
      activeContract: activeContract ?? this.activeContract,
      recentInvoices: recentInvoices ?? this.recentInvoices,
    );
  }
}
