import 'package:roomease/core/utils/app_error_message.dart';

/// Các hàm định dạng và xử lý chuỗi dùng chung cho phân hệ Quản trị viên.
class AdminFormatters {
  AdminFormatters._();

  static String formatCurrency(int amount, {String suffix = 'đ'}) {
    final isNegative = amount < 0;
    final absValue = amount.abs().toString();
    final formatted = absValue.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    final signed = isNegative ? '-$formatted' : formatted;
    return suffix.isEmpty ? signed : '$signed $suffix';
  }

  static String formatShortCurrency(int amount, {bool isVi = true}) {
    final absAmount = amount.abs();
    final prefix = amount < 0 ? '-' : '';
    if (absAmount >= 1000000000) {
      final value = (absAmount / 1000000000).toStringAsFixed(1);
      final clean = value.endsWith('.0')
          ? value.substring(0, value.length - 2)
          : value;
      return '$prefix$clean ${isVi ? 'tỷ' : 'B'}';
    }
    if (absAmount >= 1000000) {
      final value = (absAmount / 1000000).toStringAsFixed(1);
      final clean = value.endsWith('.0')
          ? value.substring(0, value.length - 2)
          : value;
      return '$prefix$clean ${isVi ? 'tr' : 'M'}';
    }
    if (absAmount >= 1000) {
      final value = (absAmount / 1000).toStringAsFixed(0);
      return '$prefix${value}K';
    }
    return formatCurrency(amount);
  }

  static String formatDate(DateTime? date, {String emptyText = '--'}) {
    if (date == null) return emptyText;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  static String formatDateTime(DateTime? date, {String emptyText = '--'}) {
    if (date == null) return emptyText;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute - ${formatDate(date)}';
  }

  static String cleanError(Object error) {
    return AppErrorMessage.format(error);
  }
}
