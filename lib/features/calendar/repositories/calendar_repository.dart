import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:roomease/features/calendar/models/calendar_event.dart';

/// Repository lấy sự kiện lịch: ngày thu tiền (hóa đơn) và ngày bảo trì (phòng).
class CalendarRepository {
  final FirebaseFirestore _firestore;

  CalendarRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Hóa đơn của tenant (`tenantUserIds` chứa uid) -> sự kiện thu tiền theo dueDate.
  Stream<List<CalendarEvent>> watchRentEvents(String uid) {
    return _firestore
        .collection('invoices')
        .where('tenantUserIds', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) {
                final data = doc.data();
                if (data['dueDate'] == null) return null;
                if ((data['status'] as String?) == 'cancelled') return null;
                return CalendarEvent.fromInvoice(doc.id, data);
              })
              .whereType<CalendarEvent>()
              .toList()
            ..sort((a, b) => a.date.compareTo(b.date));
        });
  }

  /// Hóa đơn của chủ trọ (`ownerId`) -> sự kiện thu tiền theo dueDate.
  Stream<List<CalendarEvent>> watchRentEventsForOwner(String ownerId) {
    return _firestore
        .collection('invoices')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) {
                final data = doc.data();
                if (data['dueDate'] == null) return null;
                if ((data['status'] as String?) == 'cancelled') return null;
                return CalendarEvent.fromInvoice(doc.id, data);
              })
              .whereType<CalendarEvent>()
              .toList()
            ..sort((a, b) => a.date.compareTo(b.date));
        });
  }

  /// Phòng của owner có status maintenance -> sự kiện bảo trì.
  Stream<List<CalendarEvent>> watchMaintenanceEvents(String ownerId) {
    return _firestore
        .collection('rooms')
        .where('ownerId', isEqualTo: ownerId)
        .where('status', isEqualTo: 'maintenance')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => CalendarEvent.fromRoom(doc.id, doc.data()))
              .toList();
        });
  }
}
