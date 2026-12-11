import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomease/core/utils/app_error_message.dart';

void main() {
  group('AppErrorMessage', () {
    test('formats FirebaseException permission-denied without raw error codes', () {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Missing or insufficient permissions.',
      );

      final vi = AppErrorMessage.format(error);
      final en = AppErrorMessage.format(error, isVietnamese: false);

      expect(AppErrorMessage.isPermissionDenied(error), isTrue);
      expect(vi, contains('Bạn không có quyền'));
      expect(vi, isNot(contains('PERMISSION_DENIED')));
      expect(vi, isNot(contains('cloud_firestore')));

      expect(en, contains('do not have permission'));
      expect(en, isNot(contains('PERMISSION_DENIED')));
    });

    test('formats raw stringified permission-denied exceptions cleanly', () {
      final raw = Exception(
        '[cloud_firestore/permission-denied] PERMISSION_DENIED: Missing or insufficient permissions.',
      );

      final vi = AppErrorMessage.format(raw);
      expect(AppErrorMessage.isPermissionDenied(raw), isTrue);
      expect(vi, contains('Bạn không có quyền'));
      expect(vi, isNot(contains('permission-denied')));
    });

    test('formats network and index Firestore errors cleanly', () {
      final unavailable = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
      final missingIndex = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'failed-precondition',
        message: 'The query requires an index.',
      );

      expect(AppErrorMessage.format(unavailable), contains('kết nối'));
      expect(AppErrorMessage.format(missingIndex), contains('chỉ mục'));
    });

    test('formats FirebaseAuthException cleanly', () {
      final authError = FirebaseAuthException(code: 'wrong-password');
      expect(
        AppErrorMessage.format(authError),
        'Email hoặc mật khẩu không đúng.',
      );
      expect(
        AppErrorMessage.format(authError, isVietnamese: false),
        'Invalid email or password.',
      );
    });

    test('preserves domain validation messages after stripping Exception prefix', () {
      final domainError = Exception('Hợp đồng này đã có hóa đơn tháng 12/2026.');
      expect(
        AppErrorMessage.format(domainError),
        'Hợp đồng này đã có hóa đơn tháng 12/2026.',
      );
      expect(AppErrorMessage.isPermissionDenied(domainError), isFalse);
    });
  });
}
