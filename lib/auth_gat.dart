import 'package:app_seguridad/auth/models/user_model.dart';
import 'package:app_seguridad/user/services/user_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth/screens/login_screen.dart';
import 'home/home_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // ⏳ Esperando Firebase Auth
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // ❌ No logueado
        if (!snapshot.hasData) {
          return const LoginScreen();
        }

        final firebaseUser = snapshot.data!;

        // ✅ Logueado → cargar Firestore
        return FutureBuilder<AppUser>(
          future: UserService().loadUser(firebaseUser.uid),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (userSnapshot.hasError || !userSnapshot.hasData) {
              return const Scaffold(
                body: Center(
                  child: Text('Error cargando usuario'),
                ),
              );
            }

            final currentUser = userSnapshot.data!;

            // 🚀 Home con usuario REAL
            return HomeScreen(currentUser: currentUser);
          },
        );
      },
    );
  }
}
