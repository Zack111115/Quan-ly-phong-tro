// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appName => 'RoomEase';

  @override
  String get welcome => 'Chào mừng đến với RoomEase';

  @override
  String get dashboard => 'Tổng quan';

  @override
  String get properties => 'Nhà trọ';

  @override
  String get rooms => 'Phòng';

  @override
  String get tenants => 'Người thuê';

  @override
  String get contracts => 'Hợp đồng';

  @override
  String get invoices => 'Hóa đơn';

  @override
  String get payments => 'Thanh toán';

  @override
  String get settings => 'Cài đặt';

  @override
  String get logout => 'Đăng xuất';

  @override
  String get totalRooms => 'Tổng số phòng';

  @override
  String get occupiedRooms => 'Phòng đang thuê';

  @override
  String get availableRooms => 'Phòng còn trống';

  @override
  String get monthlyRevenue => 'Doanh thu tháng này';
}
