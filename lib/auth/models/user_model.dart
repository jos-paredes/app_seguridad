import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String nombre;
  final String apellido;
  final String email; // ✅ NUEVO
  final String rol;

  // Datos personales
  final String? ciudad;
  final String? carnetIdentidad;
  final String? extension;
  final String? complemento;
  final String? telefono;

  // 📸 Foto de perfil
  final String? photoUrl;

  // 🔐 CAMPOS SOLO PARA GUARDIA
  final String? guardiaId;
  final String? descripcion;
  final String? nombreReferencia;
  final String? telefonoReferencia;
  final String? calificacion;
  final List<String>? idiomas;
  final bool? tieneAuto;

  // Vehículo (si tieneAuto == true)
  final String? placa;
  final String? modeloVehiculo;
  final String? colorVehiculo;
  final String? licenciaUrl;

  // Estado del perfil
  final bool? perfilCompleto;

  final DateTime createdAt;

  AppUser({
    required this.uid,
    required this.nombre,
    required this.apellido,
    required this.email,
    required this.rol,

    this.ciudad,
    this.carnetIdentidad,
    this.extension,
    this.complemento,
    this.photoUrl,
    this.telefono,

    // Guardia,
    this.guardiaId,
    this.descripcion,
    this.nombreReferencia,
    this.telefonoReferencia,
    this.calificacion,
    this.idiomas,
    this.tieneAuto,
    this.placa,
    this.modeloVehiculo,
    this.colorVehiculo,
    this.licenciaUrl,
    this.perfilCompleto,

    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  // ===================== TO MAP =====================
  Map<String, dynamic> toMap() => {
    'uid': uid,
    'email': email,
    'nombre': nombre,
    'apellido': apellido,
    'telefono': telefono,
    'rol': rol,

    'ciudad': ciudad,
    'carnetIdentidad': carnetIdentidad,
    'extension': extension,
    'complemento': complemento,
    'photoUrl': photoUrl,

    // Guardia
    'guardiaId': guardiaId,
    'descripcion': descripcion,
    'nombreReferencia': nombreReferencia,
    'telefonoReferencia': telefonoReferencia,
    'tieneAuto': tieneAuto,
    'placa': placa,
    'modeloVehiculo': modeloVehiculo,
    'colorVehiculo': colorVehiculo,
    'licenciaUrl': licenciaUrl,
    'perfilCompleto': perfilCompleto,

    // 🔥 SIEMPRE GUARDAR COMO TIMESTAMP
    'createdAt': Timestamp.fromDate(createdAt),
  };

  // ===================== FROM MAP =====================
  factory AppUser.fromMap(Map<String, dynamic> map) {
    final dynamic createdAtRaw = map['createdAt'];
    final vehiculo = map['vehiculo'] as Map<String, dynamic>?;
    DateTime createdAtParsed;

    if (createdAtRaw is Timestamp) {
      createdAtParsed = createdAtRaw.toDate();
    } else if (createdAtRaw is String) {
      createdAtParsed = DateTime.tryParse(createdAtRaw) ?? DateTime.now();
    } else if (createdAtRaw is DateTime) {
      createdAtParsed = createdAtRaw;
    } else {
      createdAtParsed = DateTime.now();
    }

    return AppUser(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      nombre: map['nombre'] ?? '',
      apellido: map['apellido'] ?? '',
      telefono: map['telefono'] ?? '',
      rol: map['rol'] ?? 'General',

      ciudad: map['ciudad'],
      carnetIdentidad: map['carnetIdentidad'],
      extension: map['extension'],
      complemento: map['complemento'],
      photoUrl: map['photoUrl'],

      // Guardia
      guardiaId: map['guardiaId'],
      descripcion: map['descripcion'],
      nombreReferencia: map['nombreReferencia'],
      telefonoReferencia: map['telefonoReferencia'],
      tieneAuto: map['tieneAuto'],
      placa: map['placa'],
      modeloVehiculo: map['modeloVehiculo'],
      colorVehiculo: map['colorVehiculo'],
      licenciaUrl: vehiculo?['licenciaUrl'],
      perfilCompleto: map['perfilCompleto'],

      createdAt: createdAtParsed,
    );
  }

  factory AppUser.fromFirestore(
  Map<String, dynamic> map,
  String uid,
) {
  final createdAtRaw = map['createdAt'];
  DateTime createdAtParsed;

  if (createdAtRaw is Timestamp) {
    createdAtParsed = createdAtRaw.toDate();
  } else if (createdAtRaw is String) {
    createdAtParsed = DateTime.tryParse(createdAtRaw) ?? DateTime.now();
  } else if (createdAtRaw is DateTime) {
    createdAtParsed = createdAtRaw;
  } else {
    createdAtParsed = DateTime.now();
  }

  return AppUser(
    uid: uid, // 🔑 EL UID REAL DEL DOCUMENTO
    email: map['email'] ?? '',
    nombre: map['nombre'] ?? '',
    apellido: map['apellido'] ?? '',
    telefono: map['telefono'],
    rol: map['rol'] ?? 'General',

    ciudad: map['ciudad'],
    carnetIdentidad: map['carnetIdentidad'],
    extension: map['extension'],
    complemento: map['complemento'],
    photoUrl: map['photoUrl'],

    // 🔐 GUARDIA
    guardiaId: map['guardiaId'], // ✅ AQUÍ YA LLEGA
    descripcion: map['descripcion'],
    nombreReferencia: map['nombreReferencia'],
    telefonoReferencia: map['telefonoReferencia'],
    tieneAuto: map['tieneAuto'],
    placa: map['placa'],
    modeloVehiculo: map['modeloVehiculo'],
    colorVehiculo: map['colorVehiculo'],
    licenciaUrl: map['licenciaUrl'],
    perfilCompleto: map['perfilCompleto'],

    createdAt: createdAtParsed,
  );
}


  // ===================== HELPERS =====================

  /// ✅ Es guardia
  bool get isGuardia => rol == 'Guardia';

  /// ⭐ VIP = Guardia con vehículo
  bool get isVip => isGuardia && (tieneAuto == true);

  /// 📛 Nombre completo
  String get nombreCompleto => '$nombre $apellido';
}
