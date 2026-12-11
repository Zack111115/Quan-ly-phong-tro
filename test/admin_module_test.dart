import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/features/admin/accounts/models/admin_user_model.dart';
import 'package:roomease/features/admin/accounts/repositories/admin_user_repository.dart';
import 'package:roomease/features/admin/accounts/viewmodels/admin_accounts_view_model.dart';
import 'package:roomease/features/admin/dashboard/models/admin_dashboard_model.dart';
import 'package:roomease/features/admin/dashboard/repositories/admin_dashboard_repository.dart';
import 'package:roomease/features/admin/dashboard/viewmodels/admin_dashboard_view_model.dart';
import 'package:roomease/features/admin/operations/models/admin_system_statistics.dart';
import 'package:roomease/features/admin/operations/repositories/admin_operations_repository.dart';
import 'package:roomease/features/admin/operations/viewmodels/admin_statistics_view_model.dart';
import 'package:roomease/features/admin/operations/viewmodels/admin_transactions_view_model.dart';
import 'package:roomease/features/admin/operations/views/admin_contracts_view.dart';
import 'package:roomease/features/admin/operations/views/admin_properties_view.dart';
import 'package:roomease/features/admin/settings/views/admin_settings_view.dart';
import 'package:roomease/features/admin/shared/admin_formatters.dart';
import 'package:roomease/features/admin/views/admin_dashboard_view.dart';
import 'package:roomease/features/auth/models/user_model.dart';
import 'package:roomease/features/auth/repositories/auth_repository.dart';
import 'package:roomease/features/auth/viewmodels/auth_view_model.dart';
import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/owner/settings/models/settings_model.dart';
import 'package:roomease/features/owner/settings/repositories/settings_repository.dart';

class _FakeAdminDashboardRepository implements AdminDashboardRepository {
  AdminDashboardModel dataToReturn = const AdminDashboardModel(
    totalOwners: 3,
    totalTenants: 10,
    totalAdmins: 1,
    activeUsers: 12,
    inactiveUsers: 1,
    pendingUsers: 1,
    totalProperties: 4,
    totalRooms: 20,
    availableRooms: 5,
    occupiedRooms: 14,
    maintenanceRooms: 1,
    totalContracts: 14,
    activeContracts: 12,
    terminatedContracts: 2,
    totalInvoices: 25,
    unpaidInvoices: 4,
    totalPayments: 30,
    pendingPayments: 2,
    totalConfirmedRevenue: 45000000,
    totalPendingPaymentAmount: 5000000,
    totalOutstandingInvoiceAmount: 8500000,
  );

  bool shouldThrow = false;

  @override
  Future<AdminDashboardModel> getDashboardData() async {
    if (shouldThrow) {
      throw Exception('Network error');
    }
    return dataToReturn;
  }
}

class _FakeAdminUserRepository implements AdminUserRepository {
  final StreamController<List<AdminUserModel>> _controller =
      StreamController<List<AdminUserModel>>.broadcast();
  final List<AdminUserModel> users;
  String? lastUpdatedUid;
  String? lastUpdatedStatus;
  bool shouldFailStatusUpdate = false;

  _FakeAdminUserRepository(this.users);

  @override
  String? get currentAdminUid => 'admin-1';

  @override
  Stream<List<AdminUserModel>> watchUsers() {
    Future.microtask(() {
      if (!_controller.isClosed) {
        _controller.add(users);
      }
    });
    return _controller.stream;
  }

  @override
  Future<AdminUserModel?> getUserById(String uid) async {
    for (final user in users) {
      if (user.uid == uid) return user;
    }
    return null;
  }

  @override
  Future<void> setUserStatus({
    required String uid,
    required String status,
  }) async {
    if (uid == currentAdminUid) {
      throw Exception('Không thể thay đổi tài khoản admin đang đăng nhập.');
    }
    if (shouldFailStatusUpdate) {
      throw Exception('Permission denied');
    }
    lastUpdatedUid = uid;
    lastUpdatedStatus = status;
  }

  @override
  Future<AdminUserActivitySummary> getUserActivitySummary(
    AdminUserModel user,
  ) async {
    return const AdminUserActivitySummary(
      primaryCount: 2,
      secondaryCount: 8,
      tertiaryCount: 5,
    );
  }

  void dispose() {
    _controller.close();
  }
}

class _FakeAdminOperationsRepository implements AdminOperationsRepository {
  final List<PropertyModel> properties;
  final List<RoomModel> rooms;
  final List<ContractModel> contracts;
  final List<InvoiceModel> invoices;
  final List<PaymentModel> payments;

  _FakeAdminOperationsRepository({
    this.properties = const [],
    this.rooms = const [],
    this.contracts = const [],
    this.invoices = const [],
    this.payments = const [],
  });

  @override
  Stream<List<PropertyModel>> watchProperties() => Stream.value(properties);

  @override
  Stream<List<RoomModel>> watchRooms() => Stream.value(rooms);

  @override
  Stream<List<ContractModel>> watchContracts() => Stream.value(contracts);

  @override
  Stream<List<InvoiceModel>> watchInvoices() => Stream.value(invoices);

  @override
  Stream<List<PaymentModel>> watchPayments() => Stream.value(payments);

  @override
  Stream<List<AdminViewingRequest>> watchViewingRequests() =>
      Stream.value(const []);

  @override
  Future<void> deleteViewingRequest(String requestId) async {}

  @override
  Future<AdminSystemStatistics> getSystemStatistics() async {
    return AdminSystemStatistics.computeFrom(
      rooms: rooms,
      invoices: invoices,
      payments: payments,
      referenceDate: DateTime(2026, 4, 15),
    );
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  User? get currentUser => null;

  @override
  Future<UserModel> login({required String email, required String password}) {
    throw UnimplementedError();
  }

  @override
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
    String phone = '',
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel?> getUserProfile(String uid) async => const UserModel(
    uid: 'admin-1',
    fullName: 'Quản trị viên',
    email: 'admin@roomease.vn',
    phone: '0901234567',
    role: 'admin',
    status: 'active',
  );

  @override
  Stream<UserModel?> watchUserProfile(String uid) => const Stream.empty();

  @override
  Future<void> updateProfile({
    required String uid,
    String? fullName,
    String? phone,
    String? avatarUrl,
    bool clearAvatarUrl = false,
  }) async {}
}

class _FakeSettingsRepository implements SettingsRepository {
  @override
  SettingsModel getCurrentAccount() => const SettingsModel(
    uid: 'admin-1',
    email: 'admin@roomease.vn',
    displayName: 'Quản trị viên',
  );

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}

  @override
  Future<void> deleteAccount({required String password}) async {}
}

void main() {
  group('AdminFormatters', () {
    test('formats currencies, compact values, and dates correctly', () {
      expect(AdminFormatters.formatCurrency(0), '0 đ');
      expect(AdminFormatters.formatCurrency(4500000), '4.500.000 đ');
      expect(AdminFormatters.formatShortCurrency(2500000), '2.5 tr');
      expect(
        AdminFormatters.formatShortCurrency(1200000000, isVi: false),
        '1.2 B',
      );
      expect(AdminFormatters.formatDate(DateTime(2026, 4, 5)), '05/04/2026');
      expect(
        AdminFormatters.formatDateTime(DateTime(2026, 4, 5, 8, 9)),
        '08:09 - 05/04/2026',
      );
    });
  });

  group('AdminUserModel', () {
    test('parses roles and pending/inactive/active statuses properly', () {
      final owner = AdminUserModel.fromMap({
        'fullName': 'Nguyễn Văn A',
        'email': 'owner@test.com',
        'phone': '0911111111',
        'role': 'owner',
        'status': 'active',
      }, 'uid-owner');

      expect(owner.uid, 'uid-owner');
      expect(owner.isOwner, isTrue);
      expect(owner.isActive, isTrue);
      expect(owner.localizedRoleName(true), 'Chủ trọ');
      expect(owner.localizedStatusName(false), 'Active');

      final pendingUser = AdminUserModel.fromMap({
        'fullName': 'Trần Thị B',
        'email': 'tenant@test.com',
        'role': 'tenant',
        'status': 'pending',
      }, 'uid-tenant');

      expect(pendingUser.isTenant, isTrue);
      expect(pendingUser.isPending, isTrue);
      expect(pendingUser.localizedStatusName(true), 'Chờ duyệt');
      expect(pendingUser.toUserModel().uid, 'uid-tenant');
    });
  });

  group('AdminDashboardModel & AdminDashboardViewModel', () {
    test('computes totals and occupancy rate', () {
      const model = AdminDashboardModel(
        totalOwners: 2,
        totalTenants: 8,
        totalAdmins: 1,
        totalRooms: 10,
        occupiedRooms: 7,
      );
      expect(model.totalUsers, 11);
      expect(model.occupancyRate, 70.0);
    });

    test('loads dashboard metrics and guards disposal', () async {
      final repo = _FakeAdminDashboardRepository();
      final vm = AdminDashboardViewModel(repository: repo, autoLoad: false);

      await vm.loadDashboard();
      expect(vm.isLoading, isFalse);
      expect(vm.errorMessage, isNull);
      expect(vm.dashboard?.totalUsers, 14);
      expect(vm.dashboard?.totalConfirmedRevenue, 45000000);

      repo.shouldThrow = true;
      await vm.refresh();
      expect(vm.errorMessage, 'Network error');

      vm.dispose();
      await vm.loadDashboard();
    });
  });

  group('AdminSystemStatistics', () {
    test('computes revenue, debt, methods, rooms, and top properties', () {
      final refDate = DateTime(2026, 4, 15);
      final rooms = [
        const RoomModel(
          id: 'r1',
          ownerId: 'o1',
          propertyId: 'p1',
          roomCode: 'P101',
          name: 'Phòng 101',
          floor: 1,
          area: 25,
          rentPrice: 3000000,
          status: 'occupied',
        ),
        const RoomModel(
          id: 'r2',
          ownerId: 'o1',
          propertyId: 'p1',
          roomCode: 'P102',
          name: 'Phòng 102',
          floor: 1,
          area: 20,
          rentPrice: 2500000,
          status: 'available',
        ),
      ];
      final invoices = [
        InvoiceModel(
          id: 'inv1',
          contractId: 'c1',
          propertyId: 'p1',
          roomId: 'r1',
          invoiceCode: 'HD01',
          propertyName: 'Nhà trọ A',
          roomName: 'P101',
          billingMonth: 4,
          billingYear: 2026,
          dueDate: DateTime(2026, 4, 10),
          rentAmount: 3000000,
          electricityAmount: 400000,
          waterAmount: 100000,
          serviceAmount: 100000,
          totalAmount: 3600000,
          paidAmount: 3000000,
          status: InvoiceStatus.partial,
        ),
      ];
      final payments = [
        PaymentModel(
          id: 'pay1',
          ownerId: 'o1',
          invoiceId: 'inv1',
          contractId: 'c1',
          tenantIds: const ['t1'],
          invoiceCode: 'HD01',
          propertyName: 'Nhà trọ A',
          roomName: 'P101',
          tenantNames: const ['An'],
          amount: 3000000,
          method: PaymentMethod.bankTransfer,
          status: PaymentStatus.confirmed,
          createdBy: 'o1',
          createdAt: DateTime(2026, 4, 8),
          confirmedAt: DateTime(2026, 4, 8),
        ),
        PaymentModel(
          id: 'pay2',
          ownerId: 'o1',
          invoiceId: 'inv1',
          contractId: 'c1',
          tenantIds: const ['t1'],
          invoiceCode: 'HD01',
          propertyName: 'Nhà trọ A',
          roomName: 'P101',
          tenantNames: const ['An'],
          amount: 600000,
          method: PaymentMethod.cash,
          status: PaymentStatus.pending,
          createdBy: 't1',
          createdAt: DateTime(2026, 4, 10),
        ),
      ];

      final stats = AdminSystemStatistics.computeFrom(
        rooms: rooms,
        invoices: invoices,
        payments: payments,
        referenceDate: refDate,
      );

      expect(stats.totalRevenue, 3000000);
      expect(stats.revenueThisMonth, 3000000);
      expect(stats.monthGrowthPercent, 100.0);
      expect(stats.monthlyRevenue.length, 6);
      expect(stats.totalBilled, 3600000);
      expect(stats.totalCollected, 3000000);
      expect(stats.totalDebt, 600000);
      expect(stats.confirmedCount, 1);
      expect(stats.pendingCount, 1);
      expect(stats.bankTransferAmount, 3000000);
      expect(stats.occupiedRooms, 1);
      expect(stats.availableRooms, 1);
      expect(stats.occupancyRate, 50.0);
      expect(stats.topProperties.first.propertyName, 'Nhà trọ A');
    });
  });

  group('AdminAccountsViewModel & AdminTransactionsViewModel', () {
    test('filters accounts by query, role, status and updates status', () async {
      final repo = _FakeAdminUserRepository([
        const AdminUserModel(
          uid: 'admin-1',
          fullName: 'Root Admin',
          email: 'admin@roomease.vn',
          phone: '0900000000',
          role: 'admin',
          status: 'active',
        ),
        const AdminUserModel(
          uid: 'owner-1',
          fullName: 'Chủ trọ Minh',
          email: 'minh@gmail.com',
          phone: '0901112223',
          role: 'owner',
          status: 'active',
        ),
        const AdminUserModel(
          uid: 'tenant-1',
          fullName: 'Người thuê Lan',
          email: 'lan@gmail.com',
          phone: '0903334445',
          role: 'tenant',
          status: 'inactive',
        ),
      ]);

      final vm = AdminAccountsViewModel(repository: repo);
      await Future<void>.delayed(Duration.zero);

      expect(vm.totalCount, 3);
      expect(vm.ownerCount, 1);
      expect(vm.tenantCount, 1);
      expect(vm.inactiveCount, 1);

      vm.setRoleFilter('owner');
      expect(vm.filteredUsers.map((u) => u.uid).toList(), ['owner-1']);

      vm.setRoleFilter('all');
      vm.setStatusFilter('inactive');
      expect(vm.filteredUsers.map((u) => u.uid).toList(), ['tenant-1']);

      vm.clearFilters();
      vm.setSearchQuery('lan@gmail');
      expect(vm.filteredUsers.map((u) => u.uid).toList(), ['tenant-1']);

      final selfAttempt = await vm.setUserStatus(
        uid: 'admin-1',
        status: 'inactive',
      );
      expect(selfAttempt, isFalse);
      expect(vm.errorMessage, isNotNull);

      final validAttempt = await vm.setUserStatus(
        uid: 'owner-1',
        status: 'inactive',
      );
      expect(validAttempt, isTrue);
      expect(repo.lastUpdatedUid, 'owner-1');
      expect(repo.lastUpdatedStatus, 'inactive');

      vm.dispose();
      repo.dispose();
    });

    test('filters transactions and invoices accurately', () async {
      final opsRepo = _FakeAdminOperationsRepository(
        invoices: [
          InvoiceModel(
            id: 'i1',
            contractId: 'c1',
            propertyId: 'p1',
            roomId: 'r1',
            invoiceCode: 'HD-2026-01',
            propertyName: 'Trọ Xanh',
            roomName: 'P101',
            billingMonth: 4,
            billingYear: 2026,
            dueDate: DateTime(2026, 4, 25),
            totalAmount: 3500000,
            paidAmount: 1000000,
            status: InvoiceStatus.partial,
          ),
        ],
        payments: [
          PaymentModel(
            id: 'pay1',
            ownerId: 'o1',
            invoiceId: 'i1',
            contractId: 'c1',
            tenantIds: const ['t1'],
            invoiceCode: 'HD-2026-01',
            propertyName: 'Trọ Xanh',
            roomName: 'P101',
            tenantNames: const ['Nam'],
            amount: 1000000,
            method: PaymentMethod.cash,
            status: PaymentStatus.confirmed,
            createdBy: 'o1',
          ),
        ],
      );

      final vm = AdminTransactionsViewModel(repository: opsRepo);
      await Future<void>.delayed(Duration.zero);

      expect(vm.confirmedPaymentAmount, 1000000);
      expect(vm.outstandingInvoiceAmount, 2500000);
      expect(vm.filteredPayments.length, 1);
      expect(vm.filteredInvoices.length, 1);

      vm.setSearchQuery('HD-2026');
      expect(vm.filteredPayments.length, 1);
      vm.setPaymentStatusFilter('pending');
      expect(vm.filteredPayments, isEmpty);

      vm.dispose();
    });
  });

  group('AdminDashboardView Widget', () {
    testWidgets('renders all 4 Admin tabs cleanly and switches destinations', (
      WidgetTester tester,
    ) async {
      final dashRepo = _FakeAdminDashboardRepository();
      final userRepo = _FakeAdminUserRepository([
        const AdminUserModel(
          uid: 'owner-1',
          fullName: 'Chủ trọ An',
          email: 'an@roomease.vn',
          phone: '0912345678',
          role: 'owner',
          status: 'active',
        ),
      ]);
      final opsRepo = _FakeAdminOperationsRepository(
        rooms: const [
          RoomModel(
            id: 'r1',
            ownerId: 'owner-1',
            propertyId: 'p1',
            roomCode: 'P101',
            name: 'Phòng 101',
            floor: 1,
            area: 22,
            rentPrice: 2800000,
            status: 'occupied',
          ),
        ],
        invoices: [
          InvoiceModel(
            id: 'inv1',
            contractId: 'c1',
            propertyId: 'p1',
            roomId: 'r1',
            invoiceCode: 'HD-101',
            propertyName: 'Nhà trọ An',
            roomName: 'P101',
            billingMonth: 4,
            billingYear: 2026,
            dueDate: DateTime(2026, 4, 28),
            rentAmount: 2800000,
            totalAmount: 2800000,
            paidAmount: 2800000,
            status: InvoiceStatus.paid,
          ),
        ],
        payments: [
          PaymentModel(
            id: 'pay1',
            ownerId: 'owner-1',
            invoiceId: 'inv1',
            contractId: 'c1',
            tenantIds: const ['t1'],
            invoiceCode: 'HD-101',
            propertyName: 'Nhà trọ An',
            roomName: 'P101',
            tenantNames: const ['Hoa'],
            amount: 2800000,
            method: PaymentMethod.bankTransfer,
            status: PaymentStatus.confirmed,
            createdBy: 'owner-1',
            createdAt: DateTime(2026, 4, 10),
            confirmedAt: DateTime(2026, 4, 10),
          ),
        ],
      );

      final dashVm = AdminDashboardViewModel(repository: dashRepo);
      final accountsVm = AdminAccountsViewModel(repository: userRepo);
      final txVm = AdminTransactionsViewModel(repository: opsRepo);
      final statsVm = AdminStatisticsViewModel(repository: opsRepo);
      final authVm = AuthViewModel(authRepository: _FakeAuthRepository());

      await tester.pumpWidget(
        MaterialApp(
          home: AdminDashboardView(
            currentLanguage: 'vi',
            onChangeLanguage: (_) {},
            onLogout: () async {},
            dashboardViewModel: dashVm,
            accountsViewModel: accountsVm,
            transactionsViewModel: txVm,
            statisticsViewModel: statsVm,
            authViewModel: authVm,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tab 0: Tổng quan
      expect(find.text('Trung tâm quản trị'), findsOneWidget);
      expect(find.text('45 tr'), findsOneWidget);

      // Chuyển sang Tab 1: Tài khoản
      await tester.tap(find.text('Tài khoản').last);
      await tester.pumpAndSettle();
      expect(find.text('Chủ trọ An'), findsOneWidget);

      // Chuyển sang Tab 2: Giao dịch
      await tester.tap(find.text('Giao dịch').last);
      await tester.pumpAndSettle();
      expect(find.text('HD-101'), findsOneWidget);

      // Chuyển sang Tab 3: Thống kê
      await tester.tap(find.text('Thống kê').last);
      await tester.pumpAndSettle();
      expect(find.text('Tổng doanh thu đã xác nhận'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      dashVm.dispose();
      accountsVm.dispose();
      txVm.dispose();
      statsVm.dispose();
      authVm.dispose();
      userRepo.dispose();
    });

    testWidgets('AdminPropertiesView and AdminContractsView render platform data', (
      WidgetTester tester,
    ) async {
      final opsRepo = _FakeAdminOperationsRepository(
        properties: [
          PropertyModel(
            id: 'p1',
            ownerId: 'owner-1',
            name: 'Nhà trọ Hạnh Phúc',
            address: '123 Lê Lợi',
            totalRooms: 10,
            occupiedRooms: 7,
            referenceRent: 3000000,
          ),
        ],
        rooms: const [
          RoomModel(
            id: 'r1',
            ownerId: 'owner-1',
            propertyId: 'p1',
            roomCode: 'P201',
            name: 'Phòng 201',
            floor: 2,
            area: 25,
            rentPrice: 3200000,
            status: 'available',
            isPublic: true,
            propertyName: 'Nhà trọ Hạnh Phúc',
          ),
        ],
        contracts: [
          ContractModel(
            id: 'c1',
            ownerId: 'owner-1',
            propertyId: 'p1',
            roomId: 'r1',
            contractCode: 'HD-2026-09',
            propertyName: 'Nhà trọ Hạnh Phúc',
            roomName: 'P201',
            tenantNames: const ['Nguyễn An'],
            startDate: DateTime(2026, 1, 1),
            endDate: DateTime(2026, 12, 31),
            monthlyRent: 3200000,
            deposit: 3200000,
            paymentDay: 5,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AdminPropertiesView(
            currentLanguage: 'vi',
            repository: opsRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nhà trọ Hạnh Phúc'), findsOneWidget);

      await tester.tap(find.text('Phòng trọ'));
      await tester.pumpAndSettle();
      expect(find.text('P201 - Phòng 201'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: AdminContractsView(
            currentLanguage: 'vi',
            repository: opsRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('HD-2026-09'), findsOneWidget);
    });

    testWidgets(
      'AdminSettingsView pops back to root route after confirming logout',
      (WidgetTester tester) async {
        final authVm = AuthViewModel(authRepository: _FakeAuthRepository());
        final settingsRepo = _FakeSettingsRepository();
        final isLoggedOut = ValueNotifier<bool>(false);

        await tester.pumpWidget(
          MaterialApp(
            home: ValueListenableBuilder<bool>(
              valueListenable: isLoggedOut,
              builder: (context, loggedOut, _) {
                if (loggedOut) {
                  return const Scaffold(
                    body: Center(child: Text('Màn hình đăng nhập')),
                  );
                }
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AdminSettingsView(
                              currentLanguage: 'vi',
                              onChangeLanguage: (_) {},
                              onLogout: () async {
                                isLoggedOut.value = true;
                              },
                              authViewModel: authVm,
                              settingsRepository: settingsRepo,
                            ),
                          ),
                        );
                      },
                      child: const Text('Mở cài đặt'),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mở cài đặt'));
        await tester.pumpAndSettle();
        expect(find.byType(AdminSettingsView), findsOneWidget);

        await tester.scrollUntilVisible(find.text('Đăng xuất'), 200);
        await tester.tap(find.text('Đăng xuất'));
        await tester.pumpAndSettle();

        expect(
          find.text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản Quản trị?'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
        await tester.pumpAndSettle();

        expect(isLoggedOut.value, isTrue);
        expect(find.byType(AdminSettingsView), findsNothing);
        expect(find.text('Màn hình đăng nhập'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        authVm.dispose();
        isLoggedOut.dispose();
      },
    );
  });
}
