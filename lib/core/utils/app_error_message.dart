import 'package:firebase_auth/firebase_auth.dart';

/// Chuẩn hóa thông báo lỗi kỹ thuật (Firestore, Auth, mạng) thành thông báo thân thiện.
class AppErrorMessage {
  AppErrorMessage._();

  static bool isPermissionDenied(Object error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return true;
    }

    final raw = error.toString().toLowerCase();
    return raw.contains('permission-denied') ||
        raw.contains('permission_denied') ||
        raw.contains('missing or insufficient permissions');
  }

  static String format(
    Object error, {
    bool isVietnamese = true,
    String? fallback,
  }) {
    final defaultFallback = fallback ??
        (isVietnamese
            ? 'Đã xảy ra lỗi. Vui lòng thử lại.'
            : 'Something went wrong. Please try again.');

    if (error is FirebaseAuthException) {
      return _formatAuthCode(error.code, isVietnamese: isVietnamese) ??
          defaultFallback;
    }

    if (error is FirebaseException) {
      return _formatFirestoreCode(
            error.code,
            rawMessage: error.message ?? error.toString(),
            isVietnamese: isVietnamese,
          ) ??
          _cleanMessage(error.message ?? error.toString(), defaultFallback);
    }

    final raw = error.toString();
    final lower = raw.toLowerCase();

    if (isPermissionDenied(error)) {
      return _formatFirestoreCode('permission-denied',
          rawMessage: raw, isVietnamese: isVietnamese)!;
    }

    if (lower.contains('unauthenticated') ||
        lower.contains('user-token-expired')) {
      return _formatFirestoreCode('unauthenticated',
          rawMessage: raw, isVietnamese: isVietnamese)!;
    }

    if (lower.contains('unavailable') ||
        lower.contains('network-request-failed') ||
        lower.contains('socketexception') ||
        lower.contains('failed host lookup')) {
      return _formatFirestoreCode('unavailable',
          rawMessage: raw, isVietnamese: isVietnamese)!;
    }

    if (lower.contains('deadline-exceeded') ||
        lower.contains('deadline_exceeded') ||
        lower.contains('timeoutexception')) {
      return _formatFirestoreCode('deadline-exceeded',
          rawMessage: raw, isVietnamese: isVietnamese)!;
    }

    if (lower.contains('failed-precondition') ||
        lower.contains('failed_precondition')) {
      return _formatFirestoreCode('failed-precondition',
          rawMessage: raw, isVietnamese: isVietnamese)!;
    }

    if (lower.contains('not-found') || lower.contains('not_found')) {
      return _formatFirestoreCode('not-found',
          rawMessage: raw, isVietnamese: isVietnamese)!;
    }

    if (lower.contains('already-exists') || lower.contains('already_exists')) {
      return _formatFirestoreCode('already-exists',
          rawMessage: raw, isVietnamese: isVietnamese)!;
    }

    if (lower.contains('resource-exhausted') ||
        lower.contains('resource_exhausted')) {
      return _formatFirestoreCode('resource-exhausted',
          rawMessage: raw, isVietnamese: isVietnamese)!;
    }

    return _cleanMessage(raw, defaultFallback);
  }

  static String? _formatFirestoreCode(
    String code, {
    required String rawMessage,
    required bool isVietnamese,
  }) {
    switch (code) {
      case 'permission-denied':
        return isVietnamese
            ? 'Bạn không có quyền truy cập hoặc thực hiện thao tác này. Vui lòng thử lại sau.'
            : 'You do not have permission to access or perform this action.';
      case 'unavailable':
      case 'network-request-failed':
        return isVietnamese
            ? 'Không thể kết nối tới máy chủ. Vui lòng kiểm tra kết nối mạng và thử lại.'
            : 'Unable to connect to the server. Please check your internet connection.';
      case 'deadline-exceeded':
        return isVietnamese
            ? 'Kết nối bị quá thời gian. Vui lòng thử lại.'
            : 'The request timed out. Please try again.';
      case 'not-found':
        return isVietnamese
            ? 'Không tìm thấy dữ liệu được yêu cầu.'
            : 'The requested record could not be found.';
      case 'already-exists':
        return isVietnamese
            ? 'Dữ liệu này đã tồn tại.'
            : 'This record already exists.';
      case 'unauthenticated':
        return isVietnamese
            ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
            : 'Your session has expired. Please sign in again.';
      case 'failed-precondition':
        if (rawMessage.toLowerCase().contains('index')) {
          return isVietnamese
              ? 'Hệ thống đang cập nhật chỉ mục dữ liệu. Vui lòng thử lại sau.'
              : 'Database index is not ready yet. Please try again later.';
        }
        return isVietnamese
            ? 'Không thể thực hiện thao tác với trạng thái dữ liệu hiện tại.'
            : 'Cannot complete this action in the current state.';
      case 'resource-exhausted':
        return isVietnamese
            ? 'Hệ thống đang bận. Vui lòng thử lại sau ít phút.'
            : 'The service is temporarily busy. Please try again shortly.';
      default:
        return null;
    }
  }

  static String? _formatAuthCode(
    String code, {
    required bool isVietnamese,
  }) {
    switch (code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return isVietnamese
            ? 'Email hoặc mật khẩu không đúng.'
            : 'Invalid email or password.';
      case 'email-already-in-use':
        return isVietnamese
            ? 'Email này đã được sử dụng.'
            : 'This email is already in use.';
      case 'invalid-email':
        return isVietnamese
            ? 'Địa chỉ email không hợp lệ.'
            : 'Invalid email address.';
      case 'weak-password':
        return isVietnamese
            ? 'Mật khẩu quá yếu. Vui lòng chọn mật khẩu mạnh hơn.'
            : 'The password is too weak.';
      case 'user-disabled':
        return isVietnamese
            ? 'Tài khoản này đã bị vô hiệu hóa.'
            : 'This account has been disabled.';
      case 'too-many-requests':
        return isVietnamese
            ? 'Bạn đã thao tác quá nhiều lần. Vui lòng thử lại sau.'
            : 'Too many attempts. Please try again later.';
      case 'requires-recent-login':
        return isVietnamese
            ? 'Vui lòng đăng nhập lại để thực hiện thao tác bảo mật này.'
            : 'Please sign in again to complete this security action.';
      case 'network-request-failed':
        return isVietnamese
            ? 'Không thể kết nối mạng. Vui lòng thử lại.'
            : 'Network connection failed. Please try again.';
      default:
        return null;
    }
  }

  static String _cleanMessage(String raw, String fallback) {
    var message = raw.trim();
    while (message.startsWith('Exception: ')) {
      message = message.substring('Exception: '.length).trim();
    }

    // Gỡ bỏ tiền tố dạng [plugin/code] nếu vẫn còn sót lại.
    message = message.replaceFirst(RegExp(r'^\[[^\]]+\]\s*'), '').trim();

    if (message.isEmpty || message == 'null') {
      return fallback;
    }
    return message;
  }
}
