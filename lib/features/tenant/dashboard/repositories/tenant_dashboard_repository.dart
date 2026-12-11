import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/tenants/models/tenant_model.dart';
import 'package:roomease/features/tenant/dashboard/models/tenant_dashboard_model.dart';
import 'package:roomease/features/tenant/shared/tenant_firestore_helper.dart';

class TenantDashboardRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TenantDashboardRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  Stream<TenantDashboardModel> watchDashboard() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.error(Exception('Bạn chưa đăng nhập.'));
    }

    final controller = StreamController<TenantDashboardModel>();

    StreamSubscription<List<TenantModel>>? tenantSub;
    StreamSubscription<List<ContractModel>>? contractSub;
    StreamSubscription<List<InvoiceModel>>? invoiceSub;
    StreamSubscription<List<PaymentModel>>? paymentSub;

    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? roomSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? propertySub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? ownerSub;

    List<ContractModel> contracts = [];
    List<InvoiceModel> invoices = [];
    List<PaymentModel> payments = [];

    Map<String, dynamic> roomData = {};
    Map<String, dynamic> propertyData = {};
    Map<String, dynamic> ownerData = {};

    TenantModel? primaryTenant;
    String tenantId = '';

    bool tenantLoaded = false;
    bool contractsLoaded = false;
    bool invoicesLoaded = false;
    bool paymentsLoaded = false;

    bool isClosed = false;
    int tenantVersion = 0;

    Future<void> cancelTenantSubscriptions() async {
      await contractSub?.cancel();
      await invoiceSub?.cancel();
      await paymentSub?.cancel();
      await roomSub?.cancel();
      await propertySub?.cancel();
      await ownerSub?.cancel();

      contractSub = null;
      invoiceSub = null;
      paymentSub = null;
      roomSub = null;
      propertySub = null;
      ownerSub = null;

      roomData = {};
      propertyData = {};
      ownerData = {};
    }

    void emitDashboard() {
      if (isClosed || !tenantLoaded) return;

      // Tài khoản chưa được Owner liên kết với hồ sơ Tenant.
      if (tenantId.isEmpty || primaryTenant == null) {
        controller.add(
          TenantDashboardModel(
            firebaseUid: user.uid,
            userEmail: user.email ?? '',
            tenantName: user.displayName ?? '',
          ),
        );
        return;
      }

      if (!contractsLoaded || !invoicesLoaded || !paymentsLoaded) {
        return;
      }

      try {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        final activeContracts = contracts.where((contract) {
          if (contract.status == ContractStatus.terminated) return false;
          final endDay = DateTime(
            contract.endDate.year,
            contract.endDate.month,
            contract.endDate.day,
          );
          return !endDay.isBefore(today);
        }).toList();

        activeContracts.sort((a, b) => b.endDate.compareTo(a.endDate));

        final currentContract = activeContracts.isNotEmpty
            ? activeContracts.first
            : (contracts.isNotEmpty ? contracts.first : null);

        // Thống kê hóa đơn & công nợ.
        int unpaidInvoices = 0;
        int overdueInvoices = 0;
        int outstandingDebt = 0;

        final visibleInvoices = invoices
            .where((invoice) => !invoice.isCancelled)
            .toList();

        for (final invoice in visibleInvoices) {
          if (invoice.remainingAmount > 0) {
            unpaidInvoices++;
            outstandingDebt += invoice.remainingAmount;
            if (invoice.displayStatus == InvoiceStatus.overdue) {
              overdueInvoices++;
            }
          }
        }

        // Ưu tiên hiển thị các hóa đơn còn nợ hoặc mới nhất lên đầu.
        visibleInvoices.sort((a, b) {
          final aUnpaid = a.remainingAmount > 0;
          final bUnpaid = b.remainingAmount > 0;
          if (aUnpaid != bUnpaid) return aUnpaid ? -1 : 1;
          final yearCompare = b.billingYear.compareTo(a.billingYear);
          if (yearCompare != 0) return yearCompare;
          return b.billingMonth.compareTo(a.billingMonth);
        });

        final pendingPayments = payments.where((p) => p.isPending).length;

        final roomCode = roomData['roomCode'] as String? ?? '';
        final roomName = roomData['name'] as String? ?? '';
        final displayRoomName = roomCode.isNotEmpty
            ? (roomName.isNotEmpty ? '$roomCode - $roomName' : roomCode)
            : (roomName.isNotEmpty
                  ? roomName
                  : (currentContract?.roomName ?? ''));

        final displayPropertyName =
            (propertyData['name'] as String? ?? '').isNotEmpty
            ? propertyData['name'] as String
            : (currentContract?.propertyName ?? '');

        final monthlyRent =
            (activeContracts.isNotEmpty
                ? activeContracts.first.monthlyRent
                : null) ??
            (roomData['rentPrice'] as num?)?.toInt() ??
            0;

        controller.add(
          TenantDashboardModel(
            isLinked: true,
            firebaseUid: user.uid,
            userEmail: user.email ?? '',
            tenantId: tenantId,
            tenantName: primaryTenant!.fullName,
            ownerId: primaryTenant!.ownerId,
            propertyName: displayPropertyName,
            propertyAddress: propertyData['address'] as String? ?? '',
            roomName: displayRoomName,
            roomFloor: (roomData['floor'] as num?)?.toInt(),
            roomArea: (roomData['area'] as num?)?.toDouble(),
            roomDescription: roomData['description'] as String? ?? '',
            ownerName: ownerData['fullName'] as String? ?? '',
            ownerPhone: ownerData['phone'] as String? ?? '',
            ownerEmail: ownerData['email'] as String? ?? '',
            monthlyRent: monthlyRent,
            totalContracts: activeContracts.length,
            unpaidInvoices: unpaidInvoices,
            overdueInvoices: overdueInvoices,
            pendingPayments: pendingPayments,
            outstandingDebt: outstandingDebt,
            contractEndDate: activeContracts.isNotEmpty
                ? activeContracts.first.endDate
                : currentContract?.endDate,
            activeContract: currentContract,
            recentInvoices: visibleInvoices.take(3).toList(),
          ),
        );
      } catch (error, stackTrace) {
        if (!isClosed) {
          controller.addError(error, stackTrace);
        }
      }
    }

    Future<void> handleLinkedTenants(List<TenantModel> linkedTenants) async {
      if (isClosed) return;

      tenantLoaded = true;

      if (linkedTenants.isEmpty) {
        tenantId = '';
        primaryTenant = null;
        await cancelTenantSubscriptions();

        contracts = [];
        invoices = [];
        payments = [];
        contractsLoaded = true;
        invoicesLoaded = true;
        paymentsLoaded = true;

        emitDashboard();
        return;
      }

      final selectedTenant = linkedTenants.first;

      if (selectedTenant.id == tenantId) {
        primaryTenant = selectedTenant;
        emitDashboard();
        return;
      }

      final currentVersion = ++tenantVersion;
      await cancelTenantSubscriptions();
      if (isClosed || currentVersion != tenantVersion) return;

      tenantId = selectedTenant.id;
      primaryTenant = selectedTenant;

      contracts = [];
      invoices = [];
      payments = [];
      contractsLoaded = false;
      invoicesLoaded = false;
      paymentsLoaded = false;

      contractSub =
          TenantFirestoreHelper.watchByLinkedTenantIds<ContractModel>(
            firestore: _firestore,
            auth: _auth,
            collectionName: 'contracts',
            fromMap: ContractModel.fromMap,
          ).listen(
            (list) {
              contracts = list;
              contractsLoaded = true;
              emitDashboard();
            },
            onError: (Object error) {
              if (!isClosed) controller.addError(error);
            },
          );

      invoiceSub =
          TenantFirestoreHelper.watchByLinkedTenantIds<InvoiceModel>(
            firestore: _firestore,
            auth: _auth,
            collectionName: 'invoices',
            fromMap: InvoiceModel.fromMap,
          ).listen(
            (list) {
              invoices = list;
              invoicesLoaded = true;
              emitDashboard();
            },
            onError: (Object error) {
              if (!isClosed) controller.addError(error);
            },
          );

      paymentSub =
          TenantFirestoreHelper.watchByLinkedTenantIds<PaymentModel>(
            firestore: _firestore,
            auth: _auth,
            collectionName: 'payments',
            fromMap: PaymentModel.fromMap,
          ).listen(
            (list) {
              payments = list;
              paymentsLoaded = true;
              emitDashboard();
            },
            onError: (Object error) {
              if (!isClosed) controller.addError(error);
            },
          );

      final roomId = selectedTenant.roomId ?? '';
      if (roomId.isNotEmpty) {
        roomSub = _firestore
            .collection('rooms')
            .doc(roomId)
            .snapshots()
            .listen(
              (snapshot) {
                roomData = snapshot.data() ?? {};
                emitDashboard();
              },
              onError: (Object error) {
                // Không làm sập Dashboard nếu rule chưa cho phép đọc phòng trực tiếp.
                debugPrint('Tenant room stream skipped: $error');
                roomData = {};
                emitDashboard();
              },
            );
      }

      final propertyId = selectedTenant.propertyId;
      if (propertyId.isNotEmpty) {
        propertySub = _firestore
            .collection('properties')
            .doc(propertyId)
            .snapshots()
            .listen(
              (snapshot) {
                propertyData = snapshot.data() ?? {};
                emitDashboard();
              },
              onError: (Object error) {
                debugPrint('Tenant property stream skipped: $error');
                propertyData = {};
                emitDashboard();
              },
            );
      }

      final ownerId = selectedTenant.ownerId;
      if (ownerId.isNotEmpty) {
        ownerSub = _firestore
            .collection('users')
            .doc(ownerId)
            .snapshots()
            .listen(
              (snapshot) {
                ownerData = snapshot.data() ?? {};
                emitDashboard();
              },
              onError: (Object error) {
                debugPrint('Tenant owner stream skipped: $error');
                ownerData = {};
                emitDashboard();
              },
            );
      }
    }

    tenantSub =
        TenantFirestoreHelper.watchLinkedTenants(
          firestore: _firestore,
          auth: _auth,
        ).listen(
          (tenants) {
            handleLinkedTenants(tenants);
          },
          onError: (Object error) {
            if (!isClosed) controller.addError(error);
          },
        );

    controller.onCancel = () async {
      isClosed = true;
      await tenantSub?.cancel();
      await cancelTenantSubscriptions();
    };

    return controller.stream;
  }
}
