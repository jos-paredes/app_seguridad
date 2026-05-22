import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoginService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> sendLoginSms({
    required String phoneNumber,
    required Function(String) onCodeSent,
    required Function(String) onError,
  }) async {
    bool autoVerified = false;

    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),

      verificationCompleted: (PhoneAuthCredential credential) async {
        if (autoVerified) return;
        autoVerified = true;

        try {
          await _signInWithCredential(credential);
        } catch (e) {
          onError('Error en verificación automática');
        }
      },

      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Error de verificación');
      },

      codeSent: (String verificationId, int? resendToken) {
        if (!autoVerified) {
          onCodeSent(verificationId);
        }
      },

      codeAutoRetrievalTimeout: (_) {},
    );
  }

  /// Verificar código SMS
  Future<User> verifySmsCode({
    required String verificationId,
    required String smsCode,
  }) async {
    if (_auth.currentUser != null) {
      return _auth.currentUser!;
    }

    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );

    return await _signInWithCredential(credential);
  }

  /// Iniciar sesión con credencial
  Future<User> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user == null) {
        throw Exception('Error al iniciar sesión');
      }

      // Verificar que el usuario exista en Firestore
      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        // El usuario no existe, debe registrarse primero
        await _auth.signOut();
        throw Exception(
          'No encontramos una cuenta con este número. Por favor regístrate primero',
        );
      }

      // Actualizar último login
      await _firestore.collection('users').doc(user.uid).update({
        'lastLogin': FieldValue.serverTimestamp(),
      });

      return user;
    } catch (e) {
      rethrow;
    }
  }

  /// Obtener usuario actual
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  /// Cerrar sesión
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Verificar si el usuario está logueado
  bool isLoggedIn() {
    return _auth.currentUser != null;
  }
}
