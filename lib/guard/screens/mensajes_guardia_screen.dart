import 'package:flutter/material.dart';

class MensajesGuardiaScreen extends StatelessWidget {
  const MensajesGuardiaScreen({super.key});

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
