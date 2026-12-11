import 'package:cloud_firestore/cloud_firestore.dart';

/// Các hàm định dạng và chuyển đổi dữ liệu dùng chung cho phân hệ Người thuê.
class TenantFormatters {
  TenantFormatters._();

  /// Định dạng số tiền theo dấu chấm ngăn cách hàng nghìn (vd: 1.500.000 đ).
  static String formatCurrency(int amount, {String suffix = 'đ'}) {
    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return suffix.isEmpty ? formatted : '$formatted $suffix';
  }

  /// Định dạng số thực gọn (loại bỏ .0 và số 0 thừa ở phần thập phân).
  static String formatNumber(double value) {
    if (value.truncateToDouble() == value) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Định dạng ngày theo chuẩn dd/MM/yyyy.
  static String formatDate(DateTime? date, {String emptyText = ''}) {
    if (date == null) return emptyText;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// Định dạng ngày giờ theo chuẩn HH:mm - dd/MM/yyyy.
  static String formatDateTime(DateTime? date, {String emptyText = ''}) {
    if (date == null) return emptyText;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute - ${formatDate(date)}';
  }

  /// Chuyển giá trị Timestamp/DateTime/String từ Firestore thành DateTime.
  static DateTime? parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
