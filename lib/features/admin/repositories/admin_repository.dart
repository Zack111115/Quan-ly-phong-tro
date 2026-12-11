import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:roomease/features/auth/models/user_model.dart';

class AdminRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AdminRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  Stream<List<UserModel>> watchUsers() {
    return _firestore.collection('users').snapshots().map((snapshot) {
      final users = snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data()))
          .toList();
      users.sort((a, b) => a.fullName
          .toLowerCase()
          .compareTo(b.fullName.toLowerCase()));
      return users;
    });
  }

  Future<void> setUserStatus({
    required String uid,
    required String status,
  }) async {
    if (uid == _auth.currentUser?.uid) {
      throw Exception('Không thể thay đổi tài khoản admin đang đăng nhập.');
    }
    if (!['active', 'inactive', 'pending'].contains(status)) {
      throw Exception('Trạng thái tài khoản không hợp lệ.');
    }
    await _firestore.collection('users').doc(uid).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
