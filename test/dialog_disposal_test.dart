import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/widgets/account_dialogs.dart';
import 'package:roomease/features/auth/models/user_model.dart';
import 'package:roomease/features/auth/repositories/auth_repository.dart';
import 'package:roomease/features/auth/viewmodels/auth_view_model.dart';
import 'package:roomease/features/owner/payments/views/reject_payment_dialog.dart';
import 'package:roomease/features/owner/properties/views/property_form_dialog.dart';

class _FakeAuthRepository implements AuthRepository {
  final Completer<UserModel> loginCompleter = Completer<UserModel>();

  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  User? get currentUser => null;

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) {
    return loginCompleter.future;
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
  Future<UserModel?> getUserProfile(String uid) async => null;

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

void main() {
  group('Dialog controller lifecycle safety', () {
    testWidgets('PropertyFormDialog submits and disposes without assertions', (
      WidgetTester tester,
    ) async {
      PropertyFormValues? submittedValues;
      PropertyFormValues? poppedValues;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    poppedValues = await showDialog<PropertyFormValues>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => PropertyFormDialog(
                        onError: (_) {},
                        onSubmit: (values) async {
                          await Future<void>.delayed(
                            const Duration(milliseconds: 20),
                          );
                          submittedValues = values;
                        },
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Nhà trọ Xanh');
      await tester.enterText(fields.at(1), '123 Lê Lợi');
      await tester.enterText(fields.at(2), '10');
      await tester.enterText(fields.at(3), '2500000');

      await tester.tap(find.widgetWithText(FilledButton, 'Thêm nhà trọ'));
      await tester.pumpAndSettle();

      expect(submittedValues, isNotNull);
      expect(poppedValues?.name, 'Nhà trọ Xanh');
      expect(poppedValues?.address, '123 Lê Lợi');
      expect(poppedValues?.totalRooms, 10);
      expect(poppedValues?.referenceRent, 2500000);
      expect(find.byType(PropertyFormDialog), findsNothing);
    });

    testWidgets('RejectPaymentDialog returns trimmed reason without crashing', (
      WidgetTester tester,
    ) async {
      String? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    result = await showDialog<String?>(
                      context: context,
                      builder: (_) => const RejectPaymentDialog(
                        description: 'Bạn có thể nhập lý do từ chối giao dịch.',
                      ),
                    );
                  },
                  child: const Text('Reject'),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '  Sai số tiền  ');
      await tester.tap(find.widgetWithText(FilledButton, 'Từ chối'));
      await tester.pumpAndSettle();

      expect(result, 'Sai số tiền');
      expect(find.byType(RejectPaymentDialog), findsNothing);
    });

    testWidgets('ChangePasswordDialog and DeleteAccountDialog dispose cleanly', (
      WidgetTester tester,
    ) async {
      bool? passwordChanged;
      bool? accountDeleted;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        passwordChanged = await showDialog<bool>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => ChangePasswordDialog(
                            isVietnamese: true,
                            onSubmit: ({
                              required currentPassword,
                              required newPassword,
                            }) async => null,
                          ),
                        );
                      },
                      child: const Text('Change'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        accountDeleted = await showDialog<bool>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => DeleteAccountDialog(
                            isVietnamese: true,
                            description: 'Confirm delete',
                            onSubmit: (_) async => null,
                          ),
                        );
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();

      final pwFields = find.byType(TextField);
      await tester.enterText(pwFields.at(0), 'oldpass');
      await tester.enterText(pwFields.at(1), 'newpass');
      await tester.enterText(pwFields.at(2), 'newpass');
      await tester.tap(find.widgetWithText(FilledButton, 'Xác nhận'));
      await tester.pumpAndSettle();

      expect(passwordChanged, isTrue);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'oldpass');
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa tài khoản'));
      await tester.pumpAndSettle();

      expect(accountDeleted, isTrue);
    });
  });

  group('AuthViewModel disposal safety', () {
    test('does not throw if disposed while login future is pending', () async {
      final repo = _FakeAuthRepository();
      final viewModel = AuthViewModel(authRepository: repo);

      final loginFuture = viewModel.login(
        email: 'owner@example.com',
        password: 'password123',
      );

      viewModel.dispose();

      repo.loginCompleter.complete(
        const UserModel(
          uid: 'u1',
          fullName: 'Owner',
          email: 'owner@example.com',
          role: 'owner',
          status: 'active',
        ),
      );

      final result = await loginFuture;
      expect(result, isTrue);
    });
  });
}
