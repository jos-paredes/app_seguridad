import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:app_seguridad/auth/models/user_model.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

class MensajesGeneralScreen extends StatefulWidget {
  final AppUser guardia;
  final AppUser currentUser;

  const MensajesGeneralScreen({
    super.key,
    required this.guardia,
    required this.currentUser,
  });

  @override
  State<MensajesGeneralScreen> createState() => _MensajesGeneralScreenState();
}

class _MensajesGeneralScreenState extends State<MensajesGeneralScreen> {
  final TextEditingController _mensajeController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late String _conversacionId;
  bool _isLoading = true;
  static const ADMIN_UID = 'KBfFkgjKMohjjuD3OKavOvyUpCh2';

  @override
  void initState() {
    super.initState();
    _initConversacion();
  }

  @override
  void dispose() {
    _mensajeController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initConversacion() async {
    try {
      // 🔑 BUSCAR CONVERSACIÓN ESPECÍFICA POR USUARIO Y GUARDIA
      final query = await FirebaseFirestore.instance
          .collection('conversaciones')
          .where('participantes', arrayContains: widget.currentUser.uid)
          .where('guardiaId', isEqualTo: widget.guardia.guardiaId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        _conversacionId = query.docs.first.id;
      } else {
        // Crear nueva conversación ESPECÍFICA para este guardia
        final doc = await FirebaseFirestore.instance
            .collection('conversaciones')
            .add({
              'participantes': [widget.currentUser.uid, ADMIN_UID],
              'guardiaId': widget.guardia.guardiaId,
              'guardiaNombre': widget.guardia.nombreCompleto,
              'guardiaFoto': widget.guardia.photoUrl,
              'guardiaUid': widget.guardia.uid,
              'nombreOtroUsuario': widget.currentUser.nombreCompleto,
              'fotoOtroUsuario': widget.currentUser.photoUrl,
              'ultimoMensaje': 'Conversación iniciada',
              'ultimoRemitente': widget.currentUser.uid,
              'leido': false,
              'timestamp': FieldValue.serverTimestamp(),
            });
        _conversacionId = doc.id;
        await _enviarMensajeBienvenida();
      }

      // 🔔 MARCAR COMO LEÍDO AL ENTRAR
      await _marcarComoLeido();

      setState(() => _isLoading = false);
      _scrollToBottom();
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _marcarComoLeido() async {
    try {
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(_conversacionId)
          .update({'leido': true});
    } catch (e) {
      debugPrint('Error al marcar como leído: $e');
    }
  }

  Future<void> _enviarMensajeBienvenida() async {
    final mensajeBienvenida =
        '''
¡Hola ${widget.currentUser.nombre}! 👋

Estás solicitando los servicios del guardia ${widget.guardia.guardiaId}

Puedes elegir una de las siguientes opciones:
''';

    await _enviarMensajeSistema(mensajeBienvenida);
  }

  Future<void> _enviarMensajeSistema(String mensaje) async {
    await FirebaseFirestore.instance
        .collection('conversaciones')
        .doc(_conversacionId)
        .collection('mensajes')
        .add({
          'senderId': 'SISTEMA',
          'senderNombre': 'Asistente Virtual',
          'receiverId': widget.currentUser.uid,
          'mensaje': mensaje,
          'timestamp': FieldValue.serverTimestamp(),
          'leido': true,
          'tipo': 'sistema',
        });

    await FirebaseFirestore.instance
        .collection('conversaciones')
        .doc(_conversacionId)
        .update({
          'ultimoMensaje': 'Mensaje del sistema',
          'ultimoRemitente': 'SISTEMA',
          'timestamp': FieldValue.serverTimestamp(),
        });
  }

  Future<void> _enviarMensaje() async {
    if (_mensajeController.text.trim().isEmpty) return;

    final mensaje = _mensajeController.text.trim();
    _mensajeController.clear();

    try {
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(_conversacionId)
          .collection('mensajes')
          .add({
            'senderId': widget.currentUser.uid,
            'senderNombre': widget.currentUser.nombreCompleto,
            'receiverId': ADMIN_UID,
            'mensaje': mensaje,
            'timestamp': FieldValue.serverTimestamp(),
            'leido': false,
            'tipo': 'usuario',
          });

      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(_conversacionId)
          .update({
            'ultimoMensaje': mensaje,
            'ultimoRemitente': widget.currentUser.uid,
            'leido': false,
            'timestamp': FieldValue.serverTimestamp(),
          });

      _scrollToBottom();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Error al enviar mensaje'),
          backgroundColor: Colors.amber.shade600,
        ),
      );
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ================= COMANDOS =================

  Future<void> _comandoPrecios() async {
    await _enviarMensajeSistema('''
💰 TARIFAS DE SERVICIO DE SEGURIDAD

🔹 Servicio Individual:
   • Evento corto (1-4 horas): Bs.100/hora
   • Evento medio (5-8 horas): Bs.80/hora
   • Evento largo (+8 horas): Bs.60/hora

🔹 Servicio Grupal (2 personas):
   • Evento corto (1-4 horas): Bs.90/hora
   • Evento medio (5-8 horas): Bs.70/hora
   • Evento largo (+8 horas): Bs.50/hora

📋 Incluye:
✓ Personal capacitado
✓ Equipo de comunicación
✓ Reporte post-evento
✓ Cobertura de seguro

¿Deseas contratar el servicio?
''');
    _scrollToBottom();
  }

  Future<void> _comandoFormulario() async {
    _mostrarFormularioContratacion();
  }

  void _mostrarFormularioContratacion() {
    final formKey = GlobalKey<FormState>();
    final lugarEncuentroCtrl = TextEditingController();
    final tiempoServicioCtrl = TextEditingController();
    final lugarEventoCtrl = TextEditingController();
    final nombreEventoCtrl = TextEditingController();
    final fechaEventoCtrl = TextEditingController();
    final contactoReferenciaCtrl = TextEditingController();
    String tipoEvento = 'Preste';
    String tipoServicio = 'Individual';
    String? fotoUbicacion;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: const BoxDecoration(
            color: Color(0xFFF8F9FA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.amber.shade600, Colors.amber.shade700],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Formulario de Contratación',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Guardia: ${widget.guardia.guardiaId}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),

              // Form
              Expanded(
                child: Form(
                  key: formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _buildFormField(
                        controller: lugarEventoCtrl,
                        label: 'Lugar del Evento',
                        icon: Icons.place_outlined,
                        hint: 'Ej: Centro de Convenciones',
                      ),
                      _buildFormField(
                        controller: lugarEncuentroCtrl,
                        label: 'Lugar de Encuentro',
                        icon: Icons.location_on_outlined,
                        hint: 'Ej: Av. Principal #123',
                      ),
                      _buildFormField(
                        controller: tiempoServicioCtrl,
                        label: 'Tiempo de Servicio',
                        icon: Icons.access_time,
                        hint: 'Ej: 8 horas',
                        keyboardType: TextInputType.text,
                      ),
                      _buildFormField(
                        controller: nombreEventoCtrl,
                        label: 'Nombre del Evento',
                        icon: Icons.event_note,
                        hint: 'Ej: Fiesta de 15 años',
                      ),

                      // Fecha
                      InkWell(
                        onTap: () async {
                          final fecha = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: ColorScheme.light(
                                    primary: Colors.amber.shade600,
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (fecha != null) {
                            setModalState(() {
                              fechaEventoCtrl.text = DateFormat(
                                'dd/MM/yyyy',
                              ).format(fecha);
                            });
                          }
                        },
                        child: AbsorbPointer(
                          child: _buildFormField(
                            controller: fechaEventoCtrl,
                            label: 'Fecha del Evento',
                            icon: Icons.calendar_today,
                            hint: 'Selecciona una fecha',
                          ),
                        ),
                      ),

                      _buildFormField(
                        controller: contactoReferenciaCtrl,
                        label: 'Contacto de Referencia',
                        icon: Icons.phone_outlined,
                        hint: 'Ej: +591 12345678',
                        keyboardType: TextInputType.phone,
                      ),

                      // Tipo de Evento
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.category_outlined,
                                  color: Colors.amber.shade600,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Tipo de Evento',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              children: ['Preste', 'Fiesta', 'Otro']
                                  .map(
                                    (tipo) => ChoiceChip(
                                      label: Text(tipo),
                                      selected: tipoEvento == tipo,
                                      onSelected: (selected) {
                                        setModalState(() => tipoEvento = tipo);
                                      },
                                      selectedColor: Colors.amber.shade100,
                                      labelStyle: TextStyle(
                                        color: tipoEvento == tipo
                                            ? Colors.amber.shade700
                                            : Colors.grey.shade700,
                                        fontWeight: tipoEvento == tipo
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                      ),

                      // Tipo de Servicio
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.people_outline,
                                  color: Colors.amber.shade600,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Tipo de Servicio',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: ['Individual', 'Grupal (2 personas)']
                                  .map(
                                    (tipo) => Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          right: 8,
                                        ),
                                        child: ChoiceChip(
                                          label: Center(child: Text(tipo)),
                                          selected: tipoServicio == tipo,
                                          onSelected: (selected) {
                                            setModalState(
                                              () => tipoServicio = tipo,
                                            );
                                          },
                                          selectedColor: Colors.amber.shade100,
                                          labelStyle: TextStyle(
                                            fontSize: 12,
                                            color: tipoServicio == tipo
                                                ? Colors.amber.shade700
                                                : Colors.grey.shade700,
                                            fontWeight: tipoServicio == tipo
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                      ),

                      // Foto de Ubicación
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.map_outlined,
                                  color: Colors.amber.shade600,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Foto de Ubicación (Opcional)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            InkWell(
                              onTap: () async {
                                final picker = ImagePicker();
                                final image = await picker.pickImage(
                                  source: ImageSource.gallery,
                                );
                                if (image != null) {
                                  setModalState(
                                    () => fotoUbicacion = image.path,
                                  );
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                    style: BorderStyle.solid,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      fotoUbicacion != null
                                          ? Icons.check_circle
                                          : Icons.add_photo_alternate,
                                      color: fotoUbicacion != null
                                          ? Colors.green
                                          : Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        fotoUbicacion != null
                                            ? 'Foto seleccionada'
                                            : 'Toca para seleccionar',
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Botón Enviar
                      ElevatedButton(
                        onPressed: () async {
                          if (formKey.currentState!.validate()) {
                            Navigator.pop(context);
                            await _enviarFormularioContratacion(
                              lugarEncuentro: lugarEncuentroCtrl.text,
                              tiempoServicio: tiempoServicioCtrl.text,
                              lugarEvento: lugarEventoCtrl.text,
                              nombreEvento: nombreEventoCtrl.text,
                              fechaEvento: fechaEventoCtrl.text,
                              contactoReferencia: contactoReferenciaCtrl.text,
                              tipoEvento: tipoEvento,
                              tipoServicio: tipoServicio,
                              fotoUbicacion: fotoUbicacion,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 2,
                        ),
                        child: const Text(
                          'Enviar Solicitud de Contratación',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: Colors.amber.shade600),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.amber.shade600, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.red),
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Este campo es requerido';
          }
          return null;
        },
      ),
    );
  }

  Future<void> _enviarFormularioContratacion({
    required String lugarEncuentro,
    required String tiempoServicio,
    required String lugarEvento,
    required String nombreEvento,
    required String fechaEvento,
    required String contactoReferencia,
    required String tipoEvento,
    required String tipoServicio,
    String? fotoUbicacion,
  }) async {
    try {
      // 1️⃣ CREAR SOLICITUD (ENTIDAD PRINCIPAL)
      final solicitudRef = await FirebaseFirestore.instance
          .collection('solicitudes')
          .add({
            // Relaciones
            'conversacionId': _conversacionId,

            // Usuario
            'usuarioId': widget.currentUser.uid,
            'usuarioNombre': widget.currentUser.nombreCompleto,
            'usuarioEmail': widget.currentUser.email,
            'usuarioFoto': widget.currentUser.photoUrl,

            // Guardia
            'guardiaUid': widget.guardia.uid,
            'guardiaId': widget.guardia.guardiaId,
            'guardiaNombre': widget.guardia.nombreCompleto,
            'guardiaFoto': widget.guardia.photoUrl,

            // Evento
            'lugarEncuentro': lugarEncuentro,
            'tiempoServicio': tiempoServicio,
            'lugarEvento': lugarEvento,
            'nombreEvento': nombreEvento,
            'fechaEvento': fechaEvento,
            'contactoReferencia': contactoReferencia,
            'tipoEvento': tipoEvento,
            'tipoServicio': tipoServicio,
            'fotoUbicacion': fotoUbicacion,

            // Estado
            'estado': 'pendiente',
            'createdAt': FieldValue.serverTimestamp(),
          });

      // 2️⃣ CREAR MENSAJE DE FORMULARIO (REFERENCIA A SOLICITUD)
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(_conversacionId)
          .collection('mensajes')
          .add({
            'senderId': widget.currentUser.uid,
            'senderNombre': widget.currentUser.nombreCompleto,
            'receiverId': ADMIN_UID,
            'solicitudId': solicitudRef.id,
            'mensaje':
                '''
📋 SOLICITUD DE CONTRATACIÓN

🏢 Lugar del Evento: $lugarEvento
📍 Lugar de Encuentro: $lugarEncuentro
⏱️ Tiempo de Servicio: $tiempoServicio
🎯 Nombre del Evento: $nombreEvento
📅 Fecha: $fechaEvento
📞 Contacto: $contactoReferencia
🎪 Tipo de Evento: $tipoEvento
👥 Tipo de Servicio: $tipoServicio

Estado: ⏳ Pendiente de aprobación
''',
            'timestamp': FieldValue.serverTimestamp(),
            'tipo': 'formulario',

            // 🔑 CLAVE ABSOLUTA
            'estadoSolicitud': 'pendiente',
          });

      // 3️⃣ ACTUALIZAR CONVERSACIÓN
      await FirebaseFirestore.instance
          .collection('conversaciones')
          .doc(_conversacionId)
          .update({
            'ultimoMensaje': '📋 Solicitud de contratación enviada',
            'ultimoRemitente': widget.currentUser.uid,
            'leido': false,
            'timestamp': FieldValue.serverTimestamp(),
          });

      await _enviarMensajeSistema(
        '✅ Tu solicitud fue enviada correctamente. Un administrador la revisará.',
      );

      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar solicitud: $e'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  // ================= UI =================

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
                  colors: [Colors.amber.shade400, Colors.amber.shade600],
                ),
              ),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                backgroundImage: widget.guardia.photoUrl != null
                    ? NetworkImage(widget.guardia.photoUrl!)
                    : null,
                child: widget.guardia.photoUrl == null
                    ? Icon(Icons.person, color: Colors.amber.shade600, size: 20)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.guardia.guardiaId ?? 'Guardia',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1a1a1a),
                    ),
                  ),
                  const Text(
                    'Asistente Virtual',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('conversaciones')
                        .doc(_conversacionId)
                        .collection('mensajes')
                        .orderBy('timestamp')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(child: Text('No hay mensajes'));
                      }

                      final mensajes = snapshot.data!.docs;

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: mensajes.length,
                        itemBuilder: (context, index) {
                          final mensaje =
                              mensajes[index].data() as Map<String, dynamic>;
                          final isMine =
                              mensaje['senderId'] == widget.currentUser.uid;
                          final esSistema = mensaje['senderId'] == 'SISTEMA';

                          return _buildMensajeBubble(
                            mensaje: mensaje['mensaje'] ?? '',
                            isMine: isMine,
                            esSistema: esSistema,
                            timestamp: mensaje['timestamp'],
                          );
                        },
                      );
                    },
                  ),
                ),
                // ⚡ COMANDOS SIEMPRE VISIBLES
                _buildComandos(),
                _buildInputMensaje(),
              ],
            ),
    );
  }

  Widget _buildComandos() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt, color: Colors.amber.shade600, size: 18),
              const SizedBox(width: 6),
              Text(
                'Acciones rápidas',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildComandoChip(
                  icon: Icons.attach_money,
                  label: 'Ver Precios',
                  onTap: _comandoPrecios,
                ),
                _buildComandoChip(
                  icon: Icons.assignment,
                  label: 'Llenar Formulario',
                  onTap: _comandoFormulario,
                ),
                _buildComandoChip(
                  icon: Icons.message,
                  label: 'Mensaje Personalizado',
                  onTap: () {
                    FocusScope.of(context).requestFocus(FocusNode());
                    Future.delayed(const Duration(milliseconds: 100), () {
                      _mensajeController.clear();
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildComandoChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.amber.shade600, Colors.amber.shade700],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.amber.shade200,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMensajeBubble({
    required String mensaje,
    required bool isMine,
    required bool esSistema,
    required dynamic timestamp,
  }) {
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isMine)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.amber.shade400, Colors.amber.shade600],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.admin_panel_settings,
                color: Colors.white,
                size: 16,
              ),
            ),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: isMine
                    ? LinearGradient(
                        colors: [Colors.amber.shade600, Colors.amber.shade700],
                      )
                    : null,
                color: isMine ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isMine ? 20 : 4),
                  bottomRight: Radius.circular(isMine ? 4 : 20),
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
                  Text(
                    mensaje,
                    style: TextStyle(
                      fontSize: 14,
                      color: isMine ? Colors.white : Colors.grey.shade800,
                      height: 1.4,
                    ),
                  ),
                  if (timestamp != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _formatTimestamp(timestamp),
                      style: TextStyle(
                        fontSize: 11,
                        color: isMine
                            ? Colors.white.withOpacity(0.7)
                            : Colors.grey.shade500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isMine)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person, color: Colors.blue.shade700, size: 16),
            ),
        ],
      ),
    );
  }

  Widget _buildInputMensaje() {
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
                  controller: _mensajeController,
                  decoration: InputDecoration(
                    hintText: 'Escribe un mensaje...',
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

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return '';
    try {
      final DateTime dateTime = (timestamp as Timestamp).toDate();
      return DateFormat('HH:mm').format(dateTime);
    } catch (e) {
      return '';
    }
  }
}
