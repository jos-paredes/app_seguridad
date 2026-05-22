import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CreateTestGuardsButton extends StatefulWidget {
  const CreateTestGuardsButton({super.key});

  @override
  State<CreateTestGuardsButton> createState() => _CreateTestGuardsButtonState();
}

class _CreateTestGuardsButtonState extends State<CreateTestGuardsButton> {
  bool _loading = false;
  final _firestore = FirebaseFirestore.instance;
  final _random = Random();

  // 👨 Nombres hombres
  final List<String> nombresHombres = [
    'Carlos',
    'Juan',
    'Luis',
    'Pedro',
    'Miguel',
    'Andrés',
    'Jorge',
    'Marco',
  ];

  // 👩 Nombres mujeres
  final List<String> nombresMujeres = [
    'Ana',
    'María',
    'Laura',
    'Carmen',
    'Paola',
    'Daniela',
    'Sofía',
  ];

  final List<String> apellidos = [
    'Paredes',
    'Gutiérrez',
    'Rojas',
    'Flores',
    'Mamani',
    'Quispe',
    'Vargas',
    'Torrez',
  ];

  final List<String> modelosVehiculo = [
    'Toyota Corolla',
    'Nissan Versa',
    'Suzuki Swift',
    'Hyundai Accent',
    'Kia Rio',
  ];

  final List<String> coloresVehiculo = [
    'Blanco',
    'Negro',
    'Plata',
    'Rojo',
    'Azul',
  ];

  String _randomItem(List<String> list) =>
      list[_random.nextInt(list.length)];

  String _randomPlaca() {
    final letters = String.fromCharCodes(
      List.generate(3, (_) => _random.nextInt(26) + 65),
    );
    final numbers = _random.nextInt(9000) + 1000;
    return '$letters-$numbers';
  }

  Future<void> _createUsers() async {
    setState(() => _loading = true);

    try {
      final batch = _firestore.batch();

      // 🔢 7 mujeres + 8 hombres
      final List<Map<String, String>> users = [];

      for (int i = 0; i < 7; i++) {
        users.add({
          'nombre': _randomItem(nombresMujeres),
          'apellido': _randomItem(apellidos),
        });
      }

      for (int i = 0; i < 8; i++) {
        users.add({
          'nombre': _randomItem(nombresHombres),
          'apellido': _randomItem(apellidos),
        });
      }

      users.shuffle(); // Mezclar hombres y mujeres

      for (int i = 0; i < users.length; i++) {
        final tieneAuto = _random.nextBool();
        final docRef = _firestore.collection('users').doc();

        batch.set(docRef, {
          'uid': docRef.id,
          'nombre': users[i]['nombre'],
          'apellido': users[i]['apellido'],
          'email':
              '${users[i]['nombre']!.toLowerCase()}.${users[i]['apellido']!.toLowerCase()}$i@test.com',
          'rol': 'Guardia',

          // Datos personales
          'telefono': null,
          'ciudad': null,
          'carnetIdentidad': null,
          'extension': null,
          'complemento': null,

          // Guardia
          'descripcion': null,
          'guardiaId': null,
          'nombreReferencia': null,
          'telefonoReferencia': null,
          'perfilCompleto': false,

          // Vehículo (regla obligatoria)
          'tieneAuto': tieneAuto,
          'placa': tieneAuto ? _randomPlaca() : null,
          'modeloVehiculo':
              tieneAuto ? _randomItem(modelosVehiculo) : null,
          'colorVehiculo':
              tieneAuto ? _randomItem(coloresVehiculo) : null,
          'licenciaUrl': null,

          // Sistema
          'photoUrl': null,
          'fcmTokens': [],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ 15 guardias creados (7 mujeres, 8 hombres)'),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error creando guardias: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: _loading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.group_add),
      label: const Text('Crear 15 guardias (7 mujeres)'),
      onPressed: _loading ? null : _createUsers,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
