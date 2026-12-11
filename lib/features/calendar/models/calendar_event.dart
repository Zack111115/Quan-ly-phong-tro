import 'package:cloud_firestore/cloud_firestore.dart';

class CalendarEvent {
  final String id;
  final String title;
  final String type; // 'rent' hoặc 'maintenance'
  final DateTime date;
  final String? roomName;
  final String? propertyName;
  final int? amount;

  const CalendarEvent({
    required this.id,
    required this.title,
    required this.type,
    required this.date,
    this.roomName,
    this.propertyName,
    this.amount,
  });

  bool get isRent => type == 'rent';
  bool get isMaintenance => type == 'maintenance';

  factory CalendarEvent.fromInvoice(String id, Map<String, dynamic> data) {
    final due = data['dueDate'];
    final date = due is Timestamp ? due.toDate() : DateTime.now();
    return CalendarEvent(
      id: id,
      title: 'Thu tiền phòng',
      type: 'rent',
      date: date,
      roomName: data['roomName'] as String?,
      propertyName: data['propertyName'] as String?,
      amount: (data['totalAmount'] as num?)?.toInt(),
    );
  }

  factory CalendarEvent.fromRoom(String id, Map<String, dynamic> data) {
    return CalendarEvent(
      id: id,
      title: 'Bảo trì phòng',
      type: 'maintenance',
      date: DateTime.now(),
      roomName: data['name'] as String?,
      propertyName: data['propertyName'] as String?,
    );
  }
}
