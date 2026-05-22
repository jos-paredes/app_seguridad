import 'package:flutter/material.dart';

class NotificacionesGuardiaScreen extends StatelessWidget {
  const NotificacionesGuardiaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mensajes - Guardia'),
        backgroundColor: Colors.amber.shade600,
      ),
      body: const Center(
        child: Text(
          'Mensajes asignados al guardia',
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}
