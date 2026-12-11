// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'RoomEase';

  @override
  String get welcome => 'Welcome to RoomEase';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get properties => 'Properties';

  @override
  String get rooms => 'Rooms';

  @override
  String get tenants => 'Tenants';

  @override
  String get contracts => 'Contracts';

  @override
  String get invoices => 'Invoices';

  @override
  String get payments => 'Payments';

  @override
  String get settings => 'Settings';

  @override
  String get logout => 'Log out';

  @override
  String get totalRooms => 'Total rooms';

  @override
  String get occupiedRooms => 'Occupied rooms';

  @override
  String get availableRooms => 'Available rooms';

  @override
  String get monthlyRevenue => 'Monthly revenue';
}
