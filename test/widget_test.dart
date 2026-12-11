import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/app/room_ease_app.dart';
import 'package:roomease/features/auth/models/user_model.dart';
import 'package:roomease/features/auth/repositories/auth_repository.dart';
import 'package:roomease/features/auth/viewmodels/auth_view_model.dart';
import 'package:roomease/features/auth/views/login_view.dart';

class _StubAuthRepository implements AuthRepository {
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
  testWidgets(
    'RoomEaseApp renders LoginView with Vietnamese locale and supports language switch',
    (WidgetTester tester) async {
      final authViewModel = AuthViewModel(authRepository: _StubAuthRepository());

      await tester.pumpWidget(
        RoomEaseApp(
          homeBuilder: (currentLanguage, onChangeLanguage) => LoginView(
            currentLanguage: currentLanguage,
            onChangeLanguage: onChangeLanguage,
            viewModel: authViewModel,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('RoomEase'), findsOneWidget);
      expect(find.text('Quản lý phòng trọ thông minh'), findsOneWidget);
      expect(find.text('Chào mừng trở lại!'), findsOneWidget);

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🇬🇧 English').last);
      await tester.pumpAndSettle();

      expect(find.text('Smart Room Rental Management'), findsOneWidget);
      expect(find.text('Welcome back!'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      authViewModel.dispose();
    },
  );
}
