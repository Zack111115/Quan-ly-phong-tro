import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/dashboard/models/dashboard_model.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';

class DashboardRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DashboardRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  Stream<DashboardModel> watchDashboard() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.error(Exception('Bạn chưa đăng nhập.'));
    }

    final ownerId = user.uid;

    final controller = StreamController<DashboardModel>();

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? roomSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? tenantSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? contractSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? invoiceSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? paymentSub;

    List<QueryDocumentSnapshot<Map<String, dynamic>>> rooms = [];
    List<QueryDocumentSnapshot<Map<String, dynamic>>> tenants = [];
    List<QueryDocumentSnapshot<Map<String, dynamic>>> contracts = [];
    List<QueryDocumentSnapshot<Map<String, dynamic>>> invoices = [];
    List<QueryDocumentSnapshot<Map<String, dynamic>>> payments = [];

    bool roomsLoaded = false;
    bool tenantsLoaded = false;
    bool contractsLoaded = false;
    bool invoicesLoaded = false;
    bool paymentsLoaded = false;

    Object? roomsError;
    Object? tenantsError;
    Object? contractsError;
    Object? invoicesError;
    Object? paymentsError;

    bool isClosed = false;

    void emitDashboard() {
      if (isClosed ||
          (!roomsLoaded &&
              !tenantsLoaded &&
              !contractsLoaded &&
              !invoicesLoaded &&
              !paymentsLoaded)) {
        return;
      }

      // Chỉ báo lỗi toàn trang khi tất cả các collection đều đã phản hồi và đều lỗi.
      final allLoaded =
          roomsLoaded &&
          tenantsLoaded &&
          contractsLoaded &&
          invoicesLoaded &&
          paymentsLoaded;
      if (allLoaded &&
          roomsError != null &&
          tenantsError != null &&
          contractsError != null &&
          invoicesError != null &&
          paymentsError != null) {
        controller.addError(roomsError!);
        return;
      }

      try {
        final now = DateTime.now();

        final today = DateTime(now.year, now.month, now.day);
        final monthStart = DateTime(now.year, now.month, 1);
        final nextMonthStart = DateTime(now.year, now.month + 1, 1);

        // =================================================
        // 1. THỐNG KÊ PHÒNG & NGƯỜI THUÊ
        // =================================================

        int occupiedRooms = 0;
        int availableRooms = 0;
        int maintenanceRooms = 0;

        for (final room in rooms) {
          final status = room.data()['status'];

          switch (status) {
            case 'occupied':
              occupiedRooms++;
              break;

            case 'maintenance':
              maintenanceRooms++;
              break;

            case 'available':
            default:
              availableRooms++;
              break;
          }
        }

        int activeTenants = 0;

        for (final tenant in tenants) {
          final status = tenant.data()['status'] as String? ?? 'active';

          if (status == 'active') {
            activeTenants++;
          }
        }

        // =================================================
        // 2. THỐNG KÊ HỢP ĐỒNG
        // =================================================

        int totalContracts = 0;
        int expiringContracts = 0;

        final activities = <DashboardActivity>[];

        for (final room in rooms) {
          final data = room.data();
          final createdAt = _readDate(data['createdAt']);
          final roomCode = data['roomCode'] as String? ?? '';
          final roomName = data['name'] as String? ?? '';
          final title = roomCode.isNotEmpty
              ? roomCode
              : (roomName.isNotEmpty ? roomName : 'Phòng');

          if (createdAt != null) {
            activities.add(
              DashboardActivity(
                type: 'room',
                title: title,
                date: createdAt,
              ),
            );
          }
        }

        for (final contract in contracts) {
          final data = contract.data();

          final status = data['status'] as String? ?? '';
          final endDate = _readDate(data['endDate']);

          if (status != 'terminated' && endDate != null) {
            final endDay = DateTime(endDate.year, endDate.month, endDate.day);

            if (!endDay.isBefore(today)) {
              totalContracts++;

              final daysRemaining = endDay.difference(today).inDays;

              if (daysRemaining <= 30) {
                expiringContracts++;
              }
            }
          }

          final createdAt = _readDate(data['createdAt']);
          final contractCode = data['contractCode'] as String? ?? 'Hợp đồng';

          if (createdAt != null) {
            activities.add(
              DashboardActivity(
                type: 'contract',
                title: contractCode,
                date: createdAt,
              ),
            );
          }
        }

        // =================================================
        // 3. THỐNG KÊ HÓA ĐƠN
        // =================================================

        final invoiceModels = invoices.map((doc) {
          return InvoiceModel.fromMap(doc.id, doc.data());
        }).toList();

        int unpaidInvoices = 0;
        int paidInvoices = 0;
        int outstandingDebt = 0;
        int totalInvoices = 0;

        for (final invoice in invoiceModels) {
          final status = invoice.displayStatus;

          if (status == InvoiceStatus.cancelled) {
            continue;
          }

          totalInvoices++;

          if (status == InvoiceStatus.paid) {
            paidInvoices++;
          } else {
            unpaidInvoices++;
            outstandingDebt += invoice.remainingAmount;
          }

          if (invoice.createdAt != null) {
            activities.add(
              DashboardActivity(
                type: 'invoice',
                title: invoice.invoiceCode,
                date: invoice.createdAt,
              ),
            );
          }
        }

        // =================================================
        // 4. DOANH THU VÀ PHIẾU THU CHỜ XÁC NHẬN
        // =================================================

        int revenueThisMonth = 0;
        int pendingPayments = 0;

        for (final payment in payments) {
          final data = payment.data();

          final status = data['status'] as String? ?? '';

          final paymentDate =
              _readDate(data['confirmedAt']) ?? _readDate(data['createdAt']);

          if (status == 'pending') {
            pendingPayments++;
          }

          if (status == 'confirmed') {
            final confirmedAt = _readDate(data['confirmedAt']);

            if (confirmedAt != null) {
              final isCurrentMonth =
                  !confirmedAt.isBefore(monthStart) &&
                  confirmedAt.isBefore(nextMonthStart);

              if (isCurrentMonth) {
                revenueThisMonth += (data['amount'] as num?)?.toInt() ?? 0;
              }
            }
          }

          if (paymentDate != null) {
            final invoiceCode = data['invoiceCode'] as String? ?? '';

            final transactionCode = data['transactionCode'] as String? ?? '';

            final title = invoiceCode.isNotEmpty
                ? invoiceCode
                : transactionCode.isNotEmpty
                ? transactionCode
                : 'Phiếu thanh toán';

            activities.add(
              DashboardActivity(
                type: 'payment',
                title: title,
                date: paymentDate,
              ),
            );
          }
        }

        // =================================================
        // 5. SẮP XẾP HOẠT ĐỘNG GẦN ĐÂY
        // =================================================

        activities.sort((a, b) {
          final dateA = a.date ?? DateTime(2000);
          final dateB = b.date ?? DateTime(2000);

          return dateB.compareTo(dateA);
        });

        final recentActivities = activities.take(5).toList();

        // =================================================
        // 6. HÓA ĐƠN GẦN ĐÂY
        // =================================================

        invoiceModels.sort((a, b) {
          final dateA = a.createdAt ?? DateTime(2000);
          final dateB = b.createdAt ?? DateTime(2000);

          return dateB.compareTo(dateA);
        });

        final recentInvoices = invoiceModels
            .where((invoice) => !invoice.isCancelled)
            .take(5)
            .toList();

        // =================================================
        // 7. TRẢ DỮ LIỆU DASHBOARD
        // =================================================

        controller.add(
          DashboardModel(
            totalRooms: rooms.length,
            occupiedRooms: occupiedRooms,
            availableRooms: availableRooms,
            maintenanceRooms: maintenanceRooms,
            activeTenants: activeTenants,
            totalContracts: totalContracts,
            expiringContracts: expiringContracts,
            totalInvoices: totalInvoices,
            unpaidInvoices: unpaidInvoices,
            paidInvoices: paidInvoices,
            revenueThisMonth: revenueThisMonth,
            outstandingDebt: outstandingDebt,
            pendingPayments: pendingPayments,
            recentInvoices: recentInvoices,
            recentActivities: recentActivities,
          ),
        );
      } catch (error, stackTrace) {
        if (!isClosed) {
          controller.addError(error, stackTrace);
        }
      }
    }

    // =====================================================
    // 8. LẮNG NGHE FIRESTORE
    // =====================================================

    roomSub = _firestore
        .collection('rooms')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .listen(
          (snapshot) {
            rooms = snapshot.docs;
            roomsError = null;
            roomsLoaded = true;
            emitDashboard();
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Dashboard rooms error: $error');
            rooms = [];
            roomsError = error;
            roomsLoaded = true;
            emitDashboard();
          },
        );

    tenantSub = _firestore
        .collection('tenants')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .listen(
          (snapshot) {
            tenants = snapshot.docs;
            tenantsError = null;
            tenantsLoaded = true;
            emitDashboard();
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Dashboard tenants error: $error');
            tenants = [];
            tenantsError = error;
            tenantsLoaded = true;
            emitDashboard();
          },
        );

    contractSub = _firestore
        .collection('contracts')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .listen(
          (snapshot) {
            contracts = snapshot.docs;
            contractsError = null;
            contractsLoaded = true;
            emitDashboard();
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Dashboard contracts error: $error');
            contracts = [];
            contractsError = error;
            contractsLoaded = true;
            emitDashboard();
          },
        );

    invoiceSub = _firestore
        .collection('invoices')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .listen(
          (snapshot) {
            invoices = snapshot.docs;
            invoicesError = null;
            invoicesLoaded = true;
            emitDashboard();
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Dashboard invoices error: $error');
            invoices = [];
            invoicesError = error;
            invoicesLoaded = true;
            emitDashboard();
          },
        );

    paymentSub = _firestore
        .collection('payments')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .listen(
          (snapshot) {
            payments = snapshot.docs;
            paymentsError = null;
            paymentsLoaded = true;
            emitDashboard();
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Dashboard payments error: $error');
            payments = [];
            paymentsError = error;
            paymentsLoaded = true;
            emitDashboard();
          },
        );

    // =====================================================
    // 9. HỦY STREAM
    // =====================================================

    controller.onCancel = () async {
      isClosed = true;

      await roomSub?.cancel();
      await tenantSub?.cancel();
      await contractSub?.cancel();
      await invoiceSub?.cancel();
      await paymentSub?.cancel();
    };

    return controller.stream;
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);

    return null;
  }
}
