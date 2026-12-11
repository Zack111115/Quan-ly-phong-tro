import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

class AuthRepository {
  // Firebase Authentication
  final FirebaseAuth _firebaseAuth;

  // Cloud Firestore
  final FirebaseFirestore _firestore;

  AuthRepository({FirebaseAuth? firebaseAuth, FirebaseFirestore? firestore})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  // Collection users
  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  // Theo dõi trạng thái đăng nhập
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Lấy tài khoản Firebase hiện tại
  User? get currentUser => _firebaseAuth.currentUser;

  // Đăng ký tài khoản
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
    String phone = '',
  }) async {
    try {
      // Không cho phép tự đăng ký tài khoản admin
      if (role != 'owner' && role != 'tenant') {
        throw Exception('Vai trò đăng ký không hợp lệ.');
      }

      // Tạo tài khoản Firebase Authentication
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final firebaseUser = credential.user;

      if (firebaseUser == null) {
        throw Exception('Không thể tạo tài khoản.');
      }

      // Cập nhật tên hiển thị
      await firebaseUser.updateDisplayName(fullName.trim());

      // Tạo hồ sơ người dùng (dùng email chuẩn hóa và serverTimestamp để khớp Firestore Rules)
      final normalizedEmail =
          firebaseUser.email ?? email.trim().toLowerCase();
      final now = DateTime.now();

      final userModel = UserModel(
        uid: firebaseUser.uid,
        fullName: fullName.trim(),
        email: normalizedEmail,
        phone: phone.trim(),
        role: role,
        status: 'active',
        createdAt: now,
        updatedAt: now,
      );

      final userData = userModel.toMap();
      userData['createdAt'] = FieldValue.serverTimestamp();
      userData['updatedAt'] = FieldValue.serverTimestamp();

      try {
        // Lưu hồ sơ vào Firestore
        await _usersCollection.doc(firebaseUser.uid).set(userData);
      } catch (e) {
        // Xóa tài khoản Auth vừa tạo nếu lưu hồ sơ Firestore thất bại để tránh kẹt tài khoản
        await firebaseUser.delete().catchError((_) {});
        await _firebaseAuth.signOut().catchError((_) {});
        rethrow;
      }

      return userModel;
    } on FirebaseAuthException catch (e) {
      throw Exception(_getAuthErrorMessage(e.code));
    } catch (e) {
      // Nếu tạo Auth thành công nhưng lưu Firestore thất bại,
      // không tự động xóa tài khoản để tránh mất dữ liệu ngoài ý muốn.
      rethrow;
    }
  }

  // Đăng nhập
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final firebaseUser = credential.user;

      if (firebaseUser == null) {
        throw Exception('Không thể đăng nhập.');
      }

      // Lấy hồ sơ từ Firestore
      final userModel = await getUserProfile(firebaseUser.uid);

      if (userModel == null) {
        await _firebaseAuth.signOut();
        throw Exception('Không tìm thấy hồ sơ người dùng trong hệ thống.');
      }

      // Kiểm tra trạng thái tài khoản
      if (!userModel.isActive) {
        await _firebaseAuth.signOut();
        throw Exception('Tài khoản của bạn đã bị khóa.');
      }

      return userModel;
    } on FirebaseAuthException catch (e) {
      throw Exception(_getAuthErrorMessage(e.code));
    }
  }

  // Đăng xuất
  Future<void> logout() async {
    await _firebaseAuth.signOut();
  }

  // Lấy hồ sơ người dùng theo UID
  Future<UserModel?> getUserProfile(String uid) async {
    final document = await _usersCollection.doc(uid).get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    return UserModel.fromMap(document.data()!);
  }

  // Theo dõi hồ sơ người dùng theo UID
  Stream<UserModel?> watchUserProfile(String uid) {
    return _usersCollection.doc(uid).snapshots().map((document) {
      if (!document.exists || document.data() == null) {
        return null;
      }

      return UserModel.fromMap(document.data()!);
    });
  }

  // Cập nhật thông tin cá nhân
  Future<void> updateProfile({
    required String uid,
    String? fullName,
    String? phone,
    String? avatarUrl,
    bool clearAvatarUrl = false,
  }) async {
    final Map<String, dynamic> data = {
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (fullName != null) {
      data['fullName'] = fullName.trim();
    }

    if (phone != null) {
      data['phone'] = phone.trim();
    }

    if (clearAvatarUrl) {
      data['avatarUrl'] = null;
    } else if (avatarUrl != null) {
      data['avatarUrl'] = avatarUrl.trim();
    }

    await _usersCollection.doc(uid).update(data);

    if (fullName != null && _firebaseAuth.currentUser?.uid == uid) {
      await _firebaseAuth.currentUser?.updateDisplayName(fullName.trim());
    }
  }

  // Xử lý thông báo lỗi Firebase Authentication
  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Email này đã được sử dụng.';

      case 'invalid-email':
        return 'Địa chỉ email không hợp lệ.';

      case 'weak-password':
        return 'Mật khẩu quá yếu.';

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email hoặc mật khẩu không chính xác.';

      case 'user-disabled':
        return 'Tài khoản đã bị vô hiệu hóa.';

      case 'too-many-requests':
        return 'Bạn đã thử quá nhiều lần. Vui lòng thử lại sau.';

      case 'network-request-failed':
        return 'Không thể kết nối mạng.';

      default:
        return 'Đã xảy ra lỗi xác thực: $code';
    }
  }
}
