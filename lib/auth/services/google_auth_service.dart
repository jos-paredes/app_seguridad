import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class GoogleAuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  StreamSubscription<GoogleSignInAuthenticationEvent>? _authSubscription;

  Future<void> initialize({String? clientId, String? serverClientId}) async {
    await _googleSignIn.initialize(
      clientId: clientId,
      serverClientId: serverClientId,
    );

    _authSubscription = _googleSignIn.authenticationEvents.listen(
      _handleAuthEvent,
      onError: _handleAuthError,
    );

    _googleSignIn.attemptLightweightAuthentication();
  }

  Future<void> _handleAuthEvent(GoogleSignInAuthenticationEvent event) async {
    if (event is GoogleSignInAuthenticationEventSignIn) {
      final googleUser = event.user;
      final googleAuth = await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final result = await _firebaseAuth.signInWithCredential(credential);

      final user = result.user!;
      final isNewUser = result.additionalUserInfo?.isNewUser ?? false;

      /// 🔥 CREAR USUARIO SOLO SI ES NUEVO
      if (isNewUser) {
        final displayName = user.displayName ?? '';
        final parts = displayName.split(' ');

        final appUser = AppUser(
          uid: user.uid,
          email: user.email ?? '',
          nombre: parts.isNotEmpty ? parts.first : '',
          apellido: parts.length > 1 ? parts.sublist(1).join(' ') : '',
          rol: 'General',
          photoUrl: user.photoURL,
          perfilCompleto: false,
        );

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set(appUser.toMap());
      }
    }

    if (event is GoogleSignInAuthenticationEventSignOut) {
      await _firebaseAuth.signOut();
    }
  }

  void _handleAuthError(Object e) {
    throw e;
  }

  Future<void> signIn() async {
    if (_googleSignIn.supportsAuthenticate()) {
      await _googleSignIn.authenticate();
    } else {
      throw Exception('Google Sign-In no soportado');
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.disconnect();
    await _firebaseAuth.signOut();
  }

  void dispose() {
    _authSubscription?.cancel();
  }
}
