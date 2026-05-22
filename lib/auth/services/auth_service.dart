import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _autoVerified = false;

  Future<void> sendSmsCode({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),

      verificationCompleted: (PhoneAuthCredential credential) async {
        if (_autoVerified) return;
        _autoVerified = true;

        try {
          await _auth.signInWithCredential(credential);
        } catch (_) {
          onError('Error en verificación automática');
        }
      },

      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Error desconocido');
      },

      codeSent: (String verificationId, int? resendToken) {
        if (!_autoVerified) {
          onCodeSent(verificationId);
        }
      },

      codeAutoRetrievalTimeout: (_) {},
    );
  }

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

    final result = await _auth.signInWithCredential(credential);
    return result.user!;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
