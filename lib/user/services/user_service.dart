import 'package:app_seguridad/auth/models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<AppUser> loadUser(String uid) async {
    final doc = await _firestore
        .collection('users')
        .doc(uid)
        .get();

    if (!doc.exists || doc.data() == null) {
      throw Exception('USER_NOT_FOUND');
    }

    return AppUser.fromFirestore(
      doc.data()!,
      doc.id, // 🔑 UID REAL
    );
  }
}
