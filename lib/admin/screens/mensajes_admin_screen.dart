import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:app_seguridad/auth/models/user_model.dart';
import 'package:intl/intl.dart';

class MensajesAdminScreen extends StatefulWidget {
  final AppUser currentUser;
  final String conversacionId;

  const MensajesAdminScreen({
    super.key,
    required this.currentUser,
    required this.conversacionId,
  });

  @override
  State<MensajesAdminScreen> createState() => _MensajesAdminScreenState();
}

class _MensajesAdminScreenState extends State<MensajesAdminScreen> {
  final TextEditingController _mensajeCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  Map<String, dynamic>? _infoUsuario;
  bool _isLoading = true;
  static const String QR_IMAGE_URL =
      'https://firebasestorage.googleapis.com/v0/b/app-seguridad-7e1a5.firebasestorage.app/o/qr%2Fqr.jpeg?alt=media&token=82b29d7b-124c-4094-925b-c78d1ac38157';

  @override
  void initState() {
    super.initState();
    _initScreen();
  }

  @override
  void dispose() {
    _mensajeCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _initScreen() async {
    await _cargarInfoUsuario();
    await _marcarComoLeido();
    setState(() => _isLoading = false);
    _scrollAbajo();
  }

  Future<void> _cargarInfoUsuario() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .get();

      if (doc.exists) {
        setState(() => _infoUsuario = doc.data());
      }
    } catch (e) {
      debugPrint('Error al cargar info: $e');
    }
  }

  Future<void> _marcarComoLeido() async {
    try {
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .update({'leido': true});
    } catch (e) {
      debugPrint('Error al marcar como leído: $e');
    }
  }

  Stream<QuerySnapshot> _mensajesStream() {
    return FirebaseFirestore.instance
        .collection('conversaciones')
        .doc(widget.conversacionId)
        .collection('mensajes')
        .orderBy('timestamp')
        .snapshots();
  }

  Future<void> _enviarMensaje() async {
    if (_mensajeCtrl.text.trim().isEmpty) return;

    final texto = _mensajeCtrl.text.trim();
    _mensajeCtrl.clear();

    try {
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .collection('mensajes')
          .add({
            'senderId': widget.currentUser.uid,
            'senderNombre': 'Administrador',
            'mensaje': texto,
            'timestamp': FieldValue.serverTimestamp(),
            'leido': false,
            'tipo': 'admin',
          });

      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .update({
            'ultimoMensaje': texto,
            'ultimoRemitente': widget.currentUser.uid,
            'leido': false,
            'timestamp': FieldValue.serverTimestamp(),
          });

      _scrollAbajo();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar: ${e.toString()}'),
            backgroundColor: Colors.amber.shade600,
          ),
        );
      }
    }
  }

  // ================= GESTIÓN DE SOLICITUDES =================

  Future<void> _aprobarSolicitud(String solicitudId, String mensajeId) async {
    try {
      // Mostrar diálogo de confirmación
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green.shade600, size: 28),
              const SizedBox(width: 12),
              const Text('Aprobar Solicitud'),
            ],
          ),
          content: const Text(
            '¿Estás seguro de aprobar esta solicitud? Se enviará el código QR al usuario.',
            style: TextStyle(fontSize: 15),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Aprobar'),
            ),
          ],
        ),
      );

      if (confirmar != true) return;

      // Actualizar estado en la colección solicitudes
      await FirebaseFirestore.instance
          .collection('solicitudes')
          .doc(solicitudId)
          .update({
            'estado': 'aprobado',
            'fechaAprobacion': FieldValue.serverTimestamp(),
            'aprobadoPor': widget.currentUser.uid,
          });

      // Actualizar el mensaje para que muestre el estado
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .collection('mensajes')
          .doc(mensajeId)
          .update({'estadoSolicitud': 'aprobado'});

      // Enviar mensaje de aprobación
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .collection('mensajes')
          .add({
            'senderId': 'SISTEMA',
            'senderNombre': 'Sistema',
            'mensaje':
                '✅ SOLICITUD APROBADA\n\nTu solicitud ha sido aprobada exitosamente. A continuación te enviamos el código QR para el acceso.',
            'timestamp': FieldValue.serverTimestamp(),
            'leido': false,
            'tipo': 'sistema',
          });

      // Enviar imagen del QR
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .collection('mensajes')
          .add({
            'senderId': 'SISTEMA',
            'senderNombre': 'Sistema',
            'mensaje': 'Código QR de acceso:',
            'imagenUrl': QR_IMAGE_URL,
            'timestamp': FieldValue.serverTimestamp(),
            'leido': false,
            'tipo': 'imagen',
          });

      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .update({
            'ultimoMensaje': '✅ Solicitud aprobada - QR enviado',
            'ultimoRemitente': 'SISTEMA',
            'leido': false,
            'timestamp': FieldValue.serverTimestamp(),
          });

      _scrollAbajo();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Solicitud aprobada y QR enviado'),
              ],
            ),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al aprobar: ${e.toString()}'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  Future<void> _rechazarSolicitud(String solicitudId, String mensajeId) async {
    try {
      // Mostrar diálogo para ingresar motivo
      final motivo = await showDialog<String>(
        context: context,
        builder: (context) {
          final motivoCtrl = TextEditingController();
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.cancel, color: Colors.red.shade600, size: 28),
                const SizedBox(width: 12),
                const Text('Rechazar Solicitud'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '¿Estás seguro de rechazar esta solicitud?',
                  style: TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: motivoCtrl,
                  decoration: InputDecoration(
                    labelText: 'Motivo del rechazo (opcional)',
                    hintText: 'Ej: Fecha no disponible',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancelar',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, motivoCtrl.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Rechazar'),
              ),
            ],
          );
        },
      );

      if (motivo == null) return;

      // Actualizar estado en la colección solicitudes
      await FirebaseFirestore.instance
          .collection('solicitudes')
          .doc(solicitudId)
          .update({
            'estado': 'rechazado',
            'fechaRechazo': FieldValue.serverTimestamp(),
            'rechazadoPor': widget.currentUser.uid,
            'motivoRechazo': motivo.isNotEmpty
                ? motivo
                : 'Sin motivo especificado',
          });

      // Actualizar el mensaje
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .collection('mensajes')
          .doc(mensajeId)
          .update({'estadoSolicitud': 'rechazado'});

      // Enviar mensaje de rechazo
      final mensajeRechazo = motivo.isNotEmpty
          ? '❌ SOLICITUD RECHAZADA\n\nTu solicitud ha sido rechazada.\n\nMotivo: $motivo'
          : '❌ SOLICITUD RECHAZADA\n\nTu solicitud ha sido rechazada. Por favor, contacta con el administrador para más información.';

      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .collection('mensajes')
          .add({
            'senderId': 'SISTEMA',
            'senderNombre': 'Sistema',
            'mensaje': mensajeRechazo,
            'timestamp': FieldValue.serverTimestamp(),
            'leido': false,
            'tipo': 'sistema',
          });

      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(widget.conversacionId)
          .update({
            'ultimoMensaje': '❌ Solicitud rechazada',
            'ultimoRemitente': 'SISTEMA',
            'leido': false,
            'timestamp': FieldValue.serverTimestamp(),
          });

      _scrollAbajo();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white),
                SizedBox(width: 12),
                Text('Solicitud rechazada'),
              ],
            ),
            backgroundColor: Colors.orange.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al rechazar: ${e.toString()}'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  void _scrollAbajo() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.grey.shade800),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Colors.blue.shade400, Colors.blue.shade600],
                ),
              ),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                backgroundImage: _infoUsuario?['fotoOtroUsuario'] != null
                    ? NetworkImage(_infoUsuario!['fotoOtroUsuario'])
                    : null,
                child: _infoUsuario?['fotoOtroUsuario'] == null
                    ? Icon(Icons.person, color: Colors.blue.shade600, size: 20)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _infoUsuario?['nombreOtroUsuario'] ?? 'Usuario',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1a1a1a),
                    ),
                  ),
                  Text(
                    _infoUsuario?['guardiaId'] ?? '',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.admin_panel_settings,
                  color: Colors.orange.shade700,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  'Admin',
                  style: TextStyle(
                    color: Colors.orange.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.grey.shade200, Colors.grey.shade100],
              ),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _mensajesStream(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return _buildEmptyState();
                      }

                      final mensajes = snapshot.data!.docs;

                      return ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.all(16),
                        itemCount: mensajes.length,
                        itemBuilder: (_, i) {
                          final doc = mensajes[i];
                          final data = doc.data() as Map<String, dynamic>;
                          final esAdmin =
                              data['senderId'] == widget.currentUser.uid;
                          final esSistema = data['senderId'] == 'SISTEMA';
                          final tipo = data['tipo'] ?? '';

                          return _burbujaMensaje(
                            mensajeId: doc.id,
                            mensaje: data['mensaje'] ?? '',
                            esAdmin: esAdmin,
                            esSistema: esSistema,
                            timestamp: data['timestamp'],
                            nombre: data['senderNombre'] ?? '',
                            tipo: tipo,
                            imagenUrl: data['imagenUrl'],
                            estadoSolicitud: data['estadoSolicitud'],
                            solicitudId: data['solicitudId'],
                          );
                        },
                      );
                    },
                  ),
                ),
                _inputMensaje(),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 64,
              color: Colors.blue.shade300,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No hay mensajes',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1a1a1a),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Inicia la conversación con el usuario',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _burbujaMensaje({
    required String mensajeId,
    required String mensaje,
    required bool esAdmin,
    required bool esSistema,
    required Timestamp? timestamp,
    required String nombre,
    required String tipo,
    String? imagenUrl,
    String? estadoSolicitud,
    String? solicitudId,
  }) {
    // Mensaje con imagen (QR)
    if (tipo == 'imagen' && imagenUrl != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green.shade50, Colors.green.shade100],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade600,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.qr_code,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      mensaje,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imagenUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 200,
                      alignment: Alignment.center,
                      child: CircularProgressIndicator(
                        value: progress.expectedTotalBytes != null
                            ? progress.cumulativeBytesLoaded /
                                  progress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 200,
                      color: Colors.grey.shade200,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: Colors.red.shade400,
                          ),
                          const SizedBox(height: 8),
                          const Text('Error al cargar imagen'),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Mensaje del sistema
    if (esSistema) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue.shade50, Colors.blue.shade100],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade600,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.smart_toy,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  mensaje,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade800,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Mensaje de formulario con botones
    // Mensaje de formulario con botones
    if (tipo == 'formulario') {
      if (solicitudId == null) {
        return const SizedBox.shrink();
      }

      return _buildFormularioMensaje(
        mensajeId: mensajeId,
        mensaje: mensaje,
        timestamp: timestamp,
        estadoSolicitud: estadoSolicitud,
        solicitudId: solicitudId,
      );
    }

    // Mensajes normales
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: esAdmin
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!esAdmin)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue.shade400, Colors.blue.shade600],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 16),
            ),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: esAdmin
                    ? LinearGradient(
                        colors: [Colors.amber.shade600, Colors.amber.shade700],
                      )
                    : null,
                color: esAdmin ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(esAdmin ? 20 : 4),
                  bottomRight: Radius.circular(esAdmin ? 4 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!esAdmin)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        nombre,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ),
                  Text(
                    mensaje,
                    style: TextStyle(
                      color: esAdmin ? Colors.white : Colors.grey.shade800,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  if (timestamp != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _formatTimestamp(timestamp),
                      style: TextStyle(
                        fontSize: 11,
                        color: esAdmin
                            ? Colors.white.withOpacity(0.7)
                            : Colors.grey.shade500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (esAdmin)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange.shade400, Colors.orange.shade600],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.shield, color: Colors.white, size: 16),
            ),
        ],
      ),
    );
  }

  Widget _buildFormularioMensaje({
    required String mensajeId,
    required String mensaje,
    required Timestamp? timestamp,
    required String solicitudId,
    String? estadoSolicitud,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.purple.shade50, Colors.purple.shade100],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.purple.shade200, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.shade100.withOpacity(0.5),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple.shade600, Colors.purple.shade700],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.description,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Solicitud de Contratación',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1a1a1a),
                        ),
                      ),
                      if (timestamp != null)
                        Text(
                          _formatTimestamp(timestamp),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                mensaje,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade800,
                  height: 1.5,
                ),
              ),
            ),

            // Estado de la solicitud o botones
            if (estadoSolicitud == 'aprobado') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green.shade600,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Solicitud Aprobada',
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (estadoSolicitud == 'rechazado') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cancel, color: Colors.red.shade600, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Solicitud Rechazada',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Botones de aprobar/rechazar (solo si no tiene estado)
              const SizedBox(height: 12),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _aprobarSolicitud(solicitudId, mensajeId),
                      icon: const Icon(Icons.check_circle, size: 20),
                      label: const Text('Aprobar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _rechazarSolicitud(solicitudId, mensajeId),
                      icon: const Icon(Icons.cancel, size: 20),
                      label: const Text('Rechazar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _inputMensaje() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _mensajeCtrl,
                  decoration: InputDecoration(
                    hintText: 'Responder al usuario...',
                    hintStyle: TextStyle(color: Colors.grey.shade500),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _enviarMensaje(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.amber.shade600, Colors.amber.shade700],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.shade300,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: _enviarMensaje,
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                padding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    final date = timestamp.toDate();
    return DateFormat('HH:mm').format(date);
  }
}
