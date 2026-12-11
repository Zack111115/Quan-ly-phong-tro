import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/statistics/models/statistics_model.dart';

class StatisticsRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StatisticsRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  Stream<StatisticsModel> watchStatistics() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.error(Exception('Bạn chưa đăng nhập.'));
    }

    final ownerId = user.uid;

    final controller = StreamController<StatisticsModel>();

    List<QueryDocumentSnapshot<Map<String, dynamic>>> invoiceDocs = [];
    List<QueryDocumentSnapshot<Map<String, dynamic>>> paymentDocs = [];

    bool invoicesLoaded = false;
    bool paymentsLoaded = false;

    Object? invoicesError;
    Object? paymentsError;

    StreamSubscription? invoiceSubscription;
    StreamSubscription? paymentSubscription;

    void emitStatistics() {
      if (controller.isClosed || (!invoicesLoaded && !paymentsLoaded)) {
        return;
      }

      if (invoicesLoaded &&
          paymentsLoaded &&
          invoicesError != null &&
          paymentsError != null) {
        controller.addError(invoicesError!);
        return;
      }

      try {
        final result = _calculateStatistics(
          invoiceDocs: invoiceDocs,
          paymentDocs: paymentDocs,
        );

        if (!controller.isClosed) {
          controller.add(result);
        }
      } catch (error, stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      }
    }

    invoiceSubscription = _firestore
        .collection('invoices')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .listen(
          (snapshot) {
            invoiceDocs = snapshot.docs;
            invoicesError = null;
            invoicesLoaded = true;
            emitStatistics();
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Statistics invoices error: $error');
            invoiceDocs = [];
            invoicesError = error;
            invoicesLoaded = true;
            emitStatistics();
          },
        );

    paymentSubscription = _firestore
        .collection('payments')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .listen(
          (snapshot) {
            paymentDocs = snapshot.docs;
            paymentsError = null;
            paymentsLoaded = true;
            emitStatistics();
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Statistics payments error: $error');
            paymentDocs = [];
            paymentsError = error;
            paymentsLoaded = true;
            emitStatistics();
          },
        );

    controller.onCancel = () async {
      await invoiceSubscription?.cancel();
      await paymentSubscription?.cancel();
    };

    return controller.stream;
  }

  StatisticsModel _calculateStatistics({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> invoiceDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> paymentDocs,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisMonthKey = '${now.year}-${now.month}';
    final lastMonthDate = DateTime(now.year, now.month - 1, 1);
    final lastMonthKey = '${lastMonthDate.year}-${lastMonthDate.month}';

    // =====================================================
    // 1. DÒNG TIỀN, CÔNG NỢ & CƠ CẤU NGUỒN THU TỪ HÓA ĐƠN
    // =====================================================

    int totalInvoices = 0;
    int paidInvoices = 0;
    int unpaidInvoices = 0;
    int overdueInvoices = 0;

    int totalBilled = 0;
    int totalCollected = 0;
    int outstandingDebt = 0;

    int rentRevenue = 0;
    int electricityRevenue = 0;
    int waterRevenue = 0;
    int serviceAndOtherRevenue = 0;

    for (final doc in invoiceDocs) {
      final data = doc.data();
      final status = data['status']?.toString() ?? '';

      if (status == 'cancelled') {
        continue;
      }

      totalInvoices++;

      final totalAmount = _toInt(data['totalAmount']);
      final paidAmount = _toInt(data['paidAmount']).clamp(0, totalAmount).toInt();
      final remainingAmount = (totalAmount - paidAmount)
          .clamp(0, totalAmount)
          .toInt();

      totalBilled += totalAmount;
      totalCollected += paidAmount;
      outstandingDebt += remainingAmount;

      rentRevenue += _toInt(data['rentAmount']);
      electricityRevenue += _toInt(data['electricityAmount']);
      waterRevenue += _toInt(data['waterAmount']);
      serviceAndOtherRevenue +=
          _toInt(data['serviceAmount']) + _toInt(data['otherAmount']);

      if (remainingAmount == 0) {
        paidInvoices++;
        continue;
      }

      final dueDate = _toDateTime(data['dueDate']);
      if (dueDate != null) {
        final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
        if (dueDay.isBefore(today)) {
          overdueInvoices++;
          continue;
        }
      }

      unpaidInvoices++;
    }

    // =====================================================
    // 2. DOANH THU 6 THÁNG & PHƯƠNG THỨC THANH TOÁN
    // =====================================================

    final Map<String, int> revenueByMonth = {};

    for (int i = 5; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final key = '${date.year}-${date.month}';
      revenueByMonth[key] = 0;
    }

    int totalRevenue = 0;
    int thisMonthRevenue = 0;
    int lastMonthRevenue = 0;

    int cashRevenue = 0;
    int cashCount = 0;
    int bankTransferRevenue = 0;
    int bankTransferCount = 0;

    for (final doc in paymentDocs) {
      final data = doc.data();
      final status = data['status']?.toString() ?? '';

      if (status != 'confirmed') {
        continue;
      }

      final amount = _toInt(data['amount']);
      if (amount <= 0) {
        continue;
      }

      totalRevenue += amount;

      final method = data['method']?.toString() ?? '';
      if (method == 'bank_transfer') {
        bankTransferRevenue += amount;
        bankTransferCount++;
      } else {
        cashRevenue += amount;
        cashCount++;
      }

      final confirmedAt = _toDateTime(data['confirmedAt']);
      if (confirmedAt == null) {
        continue;
      }

      final key = '${confirmedAt.year}-${confirmedAt.month}';

      if (key == thisMonthKey) {
        thisMonthRevenue += amount;
      } else if (key == lastMonthKey) {
        lastMonthRevenue += amount;
      }

      if (revenueByMonth.containsKey(key)) {
        revenueByMonth[key] = revenueByMonth[key]! + amount;
      }
    }

    final monthlyRevenues = revenueByMonth.entries.map((entry) {
      final parts = entry.key.split('-');

      return StatisticsMonth(
        year: int.parse(parts[0]),
        month: int.parse(parts[1]),
        revenue: entry.value,
      );
    }).toList();

    final sixMonthTotal = monthlyRevenues.fold<int>(
      0,
      (total, item) => total + item.revenue,
    );
    final averageMonthlyRevenue = monthlyRevenues.isEmpty
        ? 0
        : (sixMonthTotal / monthlyRevenues.length).round();

    return StatisticsModel(
      thisMonthRevenue: thisMonthRevenue,
      lastMonthRevenue: lastMonthRevenue,
      totalRevenue: totalRevenue,
      averageMonthlyRevenue: averageMonthlyRevenue,
      totalBilled: totalBilled,
      totalCollected: totalCollected,
      outstandingDebt: outstandingDebt,
      totalInvoices: totalInvoices,
      paidInvoices: paidInvoices,
      unpaidInvoices: unpaidInvoices,
      overdueInvoices: overdueInvoices,
      rentRevenue: rentRevenue,
      electricityRevenue: electricityRevenue,
      waterRevenue: waterRevenue,
      serviceAndOtherRevenue: serviceAndOtherRevenue,
      cashRevenue: cashRevenue,
      cashCount: cashCount,
      bankTransferRevenue: bankTransferRevenue,
      bankTransferCount: bankTransferCount,
      monthlyRevenues: monthlyRevenues,
    );
  }

  DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is num) return value.toInt();

    return 0;
  }
}
