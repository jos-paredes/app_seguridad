import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

Future<void> saveFcmToken(String userId) async {
  try {
    if (userId.isEmpty) return;

    final messaging = FirebaseMessaging.instance;

    // Obtener token actual
    final fcmToken = await messaging.getToken();
    if (fcmToken == null) return;

    final userRef =
        FirebaseFirestore.instance.collection('users').doc(userId);

    // ✅ USAR SET + MERGE (CLAVE)
    await userRef.set(
      {
        'fcmTokens': FieldValue.arrayUnion([fcmToken]),
        'lastActive': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    debugPrint('✅ FCM token guardado: $fcmToken');

    // 🔄 Escuchar renovación de token
    messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('🔄 Token FCM renovado: $newToken');

      await userRef.set(
        {
          'fcmTokens': FieldValue.arrayUnion([newToken]),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  } catch (e) {
    debugPrint('❌ Error al guardar FCM token: $e');
  }
}
