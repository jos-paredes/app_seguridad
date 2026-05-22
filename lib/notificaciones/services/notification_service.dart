import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Stream para notificaciones
  final StreamController<RemoteMessage> _notificationStream =
      StreamController<RemoteMessage>.broadcast();
  Stream<RemoteMessage> get notificationStream => _notificationStream.stream;

  Future<String?> initialize() async {
    // Solicitar permisos
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    debugPrint('Permisos de notificación: $settings');

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('Usuario autorizó notificaciones');
    }

    // Configurar listeners
    _setupListeners();

    // Obtener token
    final token = await _messaging.getToken();
    debugPrint('🔔 Token FCM: $token');

    return token;
  }

  void _setupListeners() {
    // NOTA: Importante - estos listeners deben estar en main.dart
    // o en un lugar que siempre esté activo

    // 1. App en primer plano
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('📱 Notificación en primer plano recibida');
      debugPrint('Título: ${message.notification?.title}');
      debugPrint('Cuerpo: ${message.notification?.body}');

      // Emitir al stream
      _notificationStream.add(message);

      // Mostrar notificación local (opcional)
      // _showLocalNotification(message);
    });

    // 2. App en segundo plano (abierta desde notificación)
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint('📱 App abierta desde notificación en segundo plano');
      debugPrint('Datos: ${message.data}');

      _notificationStream.add(message);
      _handleNotificationTap(message.data);
    });

    // 3. Token refrescado
    _messaging.onTokenRefresh.listen((newToken) {
      debugPrint('🔄 Token FCM refrescado: $newToken');
      // Guardar en backend
      // _saveTokenToBackend(newToken);
    });
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    // Navegar según los datos de la notificación
    // Ejemplo: si data['type'] == 'chat', ir a pantalla de chat
    debugPrint('Navegando con datos: $data');
  }

  // Para remover token cuando usuario hace logout
  Future<void> removeToken(String userId, String token) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'fcmTokens': FieldValue.arrayRemove([token]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('❌ Error removiendo token: $e');
    }
  }

  void dispose() {
    _notificationStream.close();
  }

  Future<void> notifyUser({
    required String userId,
    required String title,
    required String message,
    required String postulacionId
  }) async {
    await _firestore.collection('notificaciones').add({
      'userId': userId,
      'postulacionId': postulacionId, 
      'rolDestino': 'General',
      'titulo': title,
      'mensaje': message,
      'leida': false,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtLocal': DateTime.now(),
    });
  }

  Future<void> notifyAdmin({
    required String title,
    required String message,
    required String postulacionId, // ✅ NUEVO
  }) async {
    await _firestore.collection('notificaciones').add({
      'rolDestino': 'Administrador',
      'titulo': title,
      'mensaje': message,
      'postulacionId': postulacionId, // ✅ CLAVE
      'leida': false,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtLocal': DateTime.now(),
    });
  }

  // 🔔 Notificaciones para usuario General / Guardia
  Stream<QuerySnapshot> getUserNotifications(String userId) {
    return _firestore
        .collection('notificaciones')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAtLocal', descending: true)
        .snapshots();
  }

  // 🔔 Notificaciones para Administrador
  Stream<QuerySnapshot> getAdminNotifications() {
    return _firestore
        .collection('notificaciones')
        .where('rolDestino', isEqualTo: 'Administrador')
        .orderBy('createdAtLocal', descending: true)
        .snapshots();
  }

  Future<void> marcarNotificacionComoLeidaPorPostulacion(
    String postulacionId,
  ) async {
    final query = await _firestore
        .collection('notificaciones')
        .where('postulacionId', isEqualTo: postulacionId)
        .where('leida', isEqualTo: false)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      await query.docs.first.reference.update({
        'leida': true,
        'fechaLectura': FieldValue.serverTimestamp(),
      });
    }
  }
}
