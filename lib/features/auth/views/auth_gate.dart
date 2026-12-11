import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/features/auth/repositories/auth_repository.dart';
import 'package:roomease/features/admin/views/admin_dashboard_view.dart';
import 'package:roomease/features/owner/dashboard/views/owner_dashboard_view.dart';
import 'package:roomease/features/tenant/dashboard/views/tenant_dashboard_view.dart';

import '../models/user_model.dart';
import 'login_view.dart';

class AuthGate extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onChangeLanguage;

  const AuthGate({
    super.key,
    required this.currentLanguage,
    required this.onChangeLanguage,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthRepository _repository = AuthRepository();

  // Đăng xuất tài khoản hiện tại.
  Future<void> _logout() async {
    await _repository.logout();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        // Đang kiểm tra trạng thái đăng nhập.
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        // Lỗi xác thực.
        if (authSnapshot.hasError) {
          return const _ErrorScreen(
            message: 'Không thể kiểm tra trạng thái đăng nhập.',
          );
        }

        final firebaseUser = authSnapshot.data;

        // Chưa đăng nhập.
        if (firebaseUser == null) {
          return LoginView(
            currentLanguage: widget.currentLanguage,
            onChangeLanguage: widget.onChangeLanguage,
          );
        }

        // Đã đăng nhập, lấy thông tin hồ sơ Firestore.
        return StreamBuilder<UserModel?>(
          stream: _repository.watchUserProfile(firebaseUser.uid),
          builder: (context, profileSnapshot) {
            // Đang tải hồ sơ.
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingScreen();
            }

            // Lỗi tải hồ sơ.
            if (profileSnapshot.hasError) {
              return _ErrorScreen(
                message: 'Không thể tải hồ sơ người dùng. Vui lòng kiểm tra kết nối hoặc quyền truy cập Firestore.',
                onLogout: _logout,
              );
            }

            final user = profileSnapshot.data;

            // Không tìm thấy hồ sơ.
            if (user == null) {
              return _ErrorScreen(
                message: 'Không tìm thấy hồ sơ người dùng trong Firestore.',
                onLogout: _logout,
              );
            }

            // Tài khoản bị khóa.
            if (!user.isActive) {
              return _ErrorScreen(
                message: 'Tài khoản của bạn đã bị khóa.',
                onLogout: _logout,
              );
            }

            // =========================================
            // ĐIỀU HƯỚNG THEO VAI TRÒ
            // =========================================

            // OWNER
            if (user.isOwner) {
              return OwnerDashboardView(
                currentLanguage: widget.currentLanguage,
                onChangeLanguage: widget.onChangeLanguage,
                onLogout: _logout,
              );
            }

            // TENANT
            if (user.isTenant) {
              return TenantDashboardView(
                currentLanguage: widget.currentLanguage,
                onChangeLanguage: widget.onChangeLanguage,
                onLogout: _logout,
              );
            }

            // ADMIN
            if (user.isAdmin) {
              return AdminDashboardView(
                currentLanguage: widget.currentLanguage,
                onChangeLanguage: widget.onChangeLanguage,
                onLogout: _logout,
              );
            }

            // Vai trò không hợp lệ.
            return _ErrorScreen(
              message: 'Vai trò tài khoản không hợp lệ.',
              onLogout: _logout,
            );
          },
        );
      },
    );
  }
}

// =====================================================
// LOADING SCREEN
// =====================================================

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

// =====================================================
// ERROR SCREEN
// =====================================================

class _ErrorScreen extends StatelessWidget {
  final String message;
  final Future<void> Function()? onLogout;

  const _ErrorScreen({required this.message, this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),

              const SizedBox(height: 16),

              Text(message, textAlign: TextAlign.center),

              if (onLogout != null) ...[
                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: () async {
                    await onLogout!();
                  },
                  child: const Text('Đăng xuất'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
