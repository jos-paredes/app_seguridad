import 'package:app_seguridad/auth_gat.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔥 Inicializar Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 🔐 App Check (DEBUG en desarrollo)
  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
    // iosProvider: AppleProvider.debug,
  );

  // 🔔 Inicializar FCM (solo permisos + listeners)
  await _initFirebaseMessaging();

  runApp(const MyApp());
}

Future<void> _initFirebaseMessaging() async {
  final messaging = FirebaseMessaging.instance;

  // Permisos
  await messaging.requestPermission(alert: true, badge: true, sound: true);

  // Mostrar notificaciones en foreground
  await messaging.setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );

  // Listener: app en primer plano
  FirebaseMessaging.onMessage.listen((message) {
    debugPrint('📩 Notificación en primer plano');
  });

  // Listener: app abierta desde notificación
  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    debugPrint('📩 App abierta desde notificación');
  });

  // Listener: app cerrada
  final initialMessage = await messaging.getInitialMessage();
  if (initialMessage != null) {
    debugPrint('📩 App iniciada desde notificación');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tu Yunta Preste',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(), // 🔑 SIEMPRE empieza aquí
    );
  }
}
