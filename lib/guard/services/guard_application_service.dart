import 'dart:io';

import 'package:app_seguridad/notificaciones/services/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class GuardApplicationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final NotificationService _notificationService = NotificationService();

  // 🔍 Verificar si ya existe postulación por CI
  Future<bool> existsApplicationByCI(String carnetIdentidad) async {
    final query = await _firestore
        .collection('postulaciones')
        .where('carnetIdentidad', isEqualTo: carnetIdentidad)
        .limit(1)
        .get();

    return query.docs.isNotEmpty;
  }
  Future<String> uploadProfilePhoto(File photoFile, String userId) async {
    final fileName = 'profile_$userId.jpg';
    final ref = _storage.ref().child('profile_photos/$fileName');
    
    await ref.putFile(photoFile);
    return await ref.getDownloadURL();
  }

  // 📎 Subir CV
  Future<String> uploadCV(File file) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref = _storage.ref('cvs/cv_$timestamp.jpg');

    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  // 📤 Enviar postulación
  Future<void> submitApplication({
    required String userId,
    required String nombres,
    required String apellidos,
    required String telefono,
    required String carnetIdentidad,
    String? complemento,
    required String extension,
    required String descripcion,
    required String cvUrl,
    required String photoUrl,
    required String postulacionId,
  }) async {
    // 🔐 VALIDACIÓN CRÍTICA
    final exists = await existsApplicationByCI(carnetIdentidad);

    if (exists) {
      throw Exception('CI_ALREADY_EXISTS');
    }

    // 📌 Referencia con ID controlado
    final docRef = _firestore.collection('postulaciones').doc(postulacionId);

    // 📝 Guardar postulación
    await docRef.set({
      'postulacionId': postulacionId, // ✅ ID explícito
      'userId': userId,
      'nombres': nombres,
      'apellidos': apellidos,
      'telefono': telefono,
      'carnetIdentidad': carnetIdentidad,
      'complemento': complemento,
      'extension': extension,
      'descripcion': descripcion,
      'cvUrl': cvUrl,
      'photoUrl': photoUrl,
      'estado': 'En revisión',
      'fechaPostulacion': FieldValue.serverTimestamp(),
    });

    // 🔔 Notificación al usuario
    await _notificationService.notifyUser(
      userId: userId,
      title: 'Postulación recibida',
      message: 'Tu postulación fue recibida y se encuentra en revisión. Presenta este codigo al moemnto de tu entrevista: $postulacionId',
      postulacionId: postulacionId,
    );

    // 🔔 Notificación al administrador
    await _notificationService.notifyAdmin(
      title: 'Nueva postulación',
      message: 'Se recibió una nueva postulación de guardia.',
      postulacionId: postulacionId, // ✅ ENVÍO REAL
    );
  }
}
