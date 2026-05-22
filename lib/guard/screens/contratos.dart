import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:app_seguridad/auth/models/user_model.dart';

class ContratosScreen extends StatelessWidget {
  final AppUser currentUser;

  const ContratosScreen({super.key, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    // 🔐 Seguridad básica
    if (!currentUser.isGuardia || currentUser.guardiaId == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.assignment_outlined,
                size: 80,
                color: Colors.amber.shade300,
              ),
              const SizedBox(height: 16),
              Text(
                'No tienes contratos asignados',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Contratos'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.amber.shade700,
        iconTheme: IconThemeData(color: Colors.amber.shade700),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withOpacity(0.5),
              Colors.white.withOpacity(0.3),
            ],
          ),
        ),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('solicitudes')
              .where('guardiaId', isEqualTo: currentUser.guardiaId)
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            // ⏳ Cargando
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.amber.shade600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Cargando contratos...',
                      style: TextStyle(color: Colors.amber.shade700),
                    ),
                  ],
                ),
              );
            }

            // ❌ Error
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 60,
                      color: Colors.amber.shade300,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Error cargando contratos',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {},
                      child: Text(
                        'Reintentar',
                        style: TextStyle(
                          color: Colors.amber.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            // 📭 Sin contratos
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.assignment_turned_in_outlined,
                      size: 80,
                      color: Colors.amber.shade300,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'No tienes contratos asignados aún',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Los contratos aparecerán aquí cuando te sean asignados',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              );
            }

            final contratos = snapshot.data!.docs;

            return Column(
              children: [
                // Encabezado con contador
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.amber.shade600, Colors.amber.shade700],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.shade300.withOpacity(0.4),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.assignment_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Contratos Activos',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${contratos.length} asignado(s)',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Lista de contratos
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: contratos.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final data =
                          contratos[index].data() as Map<String, dynamic>;
                      return _ContratoCard(
                        data: data,
                        onViewDetails: () => _showDetallesModal(context, data),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // Función para mostrar el modal de detalles
  void _showDetallesModal(BuildContext context, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DetallesContratoModal(data: data),
    );
  }
}

// Modal de detalles del contrato
class _DetallesContratoModal extends StatelessWidget {
  final Map<String, dynamic> data;

  const _DetallesContratoModal({required this.data});

  String _formatDateTime(String? dateString) {
    if (dateString == null) return 'No especificada';
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('EEEE, dd MMMM yyyy', 'es_ES').add_Hm().format(date);
    } catch (e) {
      return dateString;
    }
  }
  String _formatTiempoServicio(dynamic value) {
    if (value == null) return 'No especificada';

    if (value is int) {
      return value == 1 ? '1 hora' : '$value horas';
    }

    final int? horas = int.tryParse(value.toString());
    if (horas != null) {
      return horas == 1 ? '1 hora' : '$horas horas';
    }

    return 'No especificada';
  }

  String _formatDateOnly(String? dateString) {
    if (dateString == null) return 'No especificada';
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd/MM/yyyy', 'es_ES').format(date);
    } catch (e) {
      return dateString;
    }
  }

  String _formatTimeOnly(String? dateString) {
    if (dateString == null) return 'No especificada';
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('HH:mm', 'es_ES').format(date);
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            children: [
              // Indicador de arrastre
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Encabezado del modal
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.amber.shade600, Colors.amber.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.assignment_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data['nombreEvento'] ?? 'Evento sin nombre',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatDateTime(data['fechaEvento']),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),

              // Contenido del modal
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sección 1: Información General
                      _buildSeccion(
                        titulo: 'Información General',
                        icon: Icons.info_outline_rounded,
                        children: [
                          _buildDetalleItem(
                            label: 'Estado del Contrato',
                            value:
                                data['estado']?.toString().toUpperCase() ??
                                'DESCONOCIDO',
                            isHighlighted: true,
                            valueColor: data['estado'] == 'aprobado'
                                ? Colors.green.shade600
                                : data['estado'] == 'pendiente'
                                ? Colors.orange.shade600
                                : Colors.red.shade600,
                          ),
                          _buildDetalleItem(
                            label: 'Tipo de Servicio',
                            value: data['tipoServicio'] ?? 'No especificado',
                          ),
                          _buildDetalleItem(
                            label: 'Código del Contrato',
                            value:
                                data['codigo'] ??
                                data['id']?.substring(0, 8) ??
                                'N/A',
                            isCode: true,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Sección 2: Datos del Evento
                      _buildSeccion(
                        titulo: 'Datos del Evento',
                        icon: Icons.event_rounded,
                        children: [
                          _buildDetalleItem(
                            label: 'Fecha del Evento',
                            value: _formatDateOnly(data['fechaEvento']),
                            icon: Icons.calendar_today_outlined,
                          ),
                          _buildDetalleItem(
                            label: 'Hora del Evento',
                            value: _formatTimeOnly(data['fechaEvento']),
                            icon: Icons.access_time_rounded,
                          ),
                          _buildDetalleItem(
                            label: 'Duración Estimada',
                            value: _formatTiempoServicio(
                              data['tiempoServicio'],
                            ),
                            icon: Icons.timer_outlined,
                          ),
                          _buildDetalleItem(
                            label: 'Lugar del Evento',
                            value: data['lugarEvento'] ?? 'No especificado',
                            icon: Icons.location_on_outlined,
                            maxLines: 3,
                          ),
                          _buildDetalleItem(
                            label: 'Descripción del Evento',
                            value:
                                data['descripcionEvento'] ??
                                'No hay descripción disponible',
                            icon: Icons.description_outlined,
                            maxLines: 5,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Sección 3: Datos del Cliente
                      _buildSeccion(
                        titulo: 'Datos del Cliente',
                        icon: Icons.person_outline_rounded,
                        children: [
                          _buildDetalleItem(
                            label: 'Nombre del Cliente',
                            value: data['usuarioNombre'] ?? 'No especificado',
                            icon: Icons.person_outline_rounded,
                          ),
                          _buildDetalleItem(
                            label: 'Teléfono de Contacto',
                            value: data['usuarioTelefono'] ?? 'No especificado',
                            icon: Icons.phone_outlined,
                          ),
                          _buildDetalleItem(
                            label: 'Email de Contacto',
                            value: data['usuarioEmail'] ?? 'No especificado',
                            icon: Icons.email_outlined,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Sección 4: Requisitos Especiales
                      if (data['requisitosEspeciales'] != null &&
                          data['requisitosEspeciales'].toString().isNotEmpty)
                        _buildSeccion(
                          titulo: 'Requisitos Especiales',
                          icon: Icons.warning_amber_outlined,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.amber.shade200,
                                ),
                              ),
                              child: Text(
                                data['requisitosEspeciales'],
                                style: TextStyle(
                                  color: Colors.grey.shade800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),

                      const SizedBox(height: 24),

                      // Sección 5: Información de Pago
                      _buildSeccion(
                        titulo: 'Información de Pago',
                        icon: Icons.payments_outlined,
                        children: [
                          _buildDetalleItem(
                            label: 'Tarifa Acordada',
                            value: data['tarifa'] != null
                                ? '\$${data['tarifa']}'
                                : 'Por definir',
                            icon: Icons.attach_money_outlined,
                            isHighlighted: true,
                            valueColor: Colors.green.shade600,
                          ),
                          _buildDetalleItem(
                            label: 'Método de Pago',
                            value: data['metodoPago'] ?? 'No especificado',
                            icon: Icons.credit_card_outlined,
                          ),
                          _buildDetalleItem(
                            label: 'Horas Contratadas',
                            value:
                                data['horasContratadas']?.toString() ??
                                'No especificado',
                            icon: Icons.timer_outlined,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Botones de acción
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                // Acción para compartir/exportar
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                side: BorderSide(color: Colors.amber.shade400),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.share_outlined,
                                    size: 18,
                                    color: Colors.amber.shade700,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Compartir',
                                    style: TextStyle(
                                      color: Colors.amber.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                // Acción principal (contactar, aceptar, etc.)
                              },
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                backgroundColor: Colors.amber.shade600,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.message_outlined, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Contactar',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSeccion({
    required String titulo,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: Colors.amber.shade700),
            ),
            const SizedBox(width: 12),
            Text(
              titulo,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.amber.shade800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }

  Widget _buildDetalleItem({
    required String label,
    required String value,
    IconData? icon,
    bool isHighlighted = false,
    bool isCode = false,
    Color? valueColor,
    int maxLines = 2,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null)
            Container(
              margin: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: 18, color: Colors.amber.shade500),
            ),
          if (icon != null) const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: isHighlighted
                      ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                      : null,
                  decoration: isHighlighted
                      ? BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.amber.shade200),
                        )
                      : null,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: isHighlighted ? 14 : 14,
                      fontWeight: isHighlighted
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: valueColor ?? Colors.grey.shade800,
                      fontFamily: isCode ? 'monospace' : null,
                      letterSpacing: isCode ? 1.2 : null,
                    ),
                    maxLines: maxLines,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContratoCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onViewDetails;

  const _ContratoCard({required this.data, required this.onViewDetails});

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Fecha no especificada';
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd/MM/yyyy – HH:mm').format(date);
    } catch (e) {
      return dateString;
    }
  }


  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.shade100.withOpacity(0.5),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(color: Colors.amber.shade100, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encabezado con título y estado
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.event_rounded,
                            size: 20,
                            color: Colors.amber.shade600,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              data['nombreEvento'] ?? 'Evento sin nombre',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.amber.shade800,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(data['fechaEvento']),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _EstadoBadge(estado: data['estado']),
              ],
            ),

            const SizedBox(height: 16),

            // Línea separadora
            Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.amber.shade50,
                    Colors.amber.shade200,
                    Colors.amber.shade50,
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Información del contrato
            _InfoRow(
              icon: Icons.person_outline_rounded,
              label: 'Cliente',
              value: data['usuarioNombre'] ?? 'No especificado',
            ),

            const SizedBox(height: 10),

            _InfoRow(
              icon: Icons.category_outlined,
              label: 'Tipo de servicio',
              value: data['tipoServicio'] ?? 'No especificado',
              iconColor: Colors.amber.shade500,
            ),

            const SizedBox(height: 10),

            _InfoRow(
              icon: Icons.location_on_outlined,
              label: 'Lugar',
              value: data['lugarEvento'] ?? 'No especificado',
              iconColor: Colors.amber.shade500,
            ),

            const SizedBox(height: 16),

            // Botón de detalles
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.amber.shade50, Colors.amber.shade100],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: TextButton(
                onPressed: onViewDetails, // Aquí se usa el callback
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.visibility_outlined,
                      size: 18,
                      color: Colors.amber.shade700,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Ver detalles completos',
                      style: TextStyle(
                        color: Colors.amber.shade700,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor = Colors.grey,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade800,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EstadoBadge extends StatelessWidget {
  final String? estado;

  const _EstadoBadge({this.estado});

  Color _getColor() {
    switch (estado) {
      case 'aprobado':
        return Colors.green.shade500;
      case 'pendiente':
        return Colors.orange.shade500;
      case 'rechazado':
        return Colors.red.shade500;
      default:
        return Colors.grey.shade500;
    }
  }

  Color _getBackgroundColor() {
    switch (estado) {
      case 'aprobado':
        return Colors.green.shade50;
      case 'pendiente':
        return Colors.orange.shade50;
      case 'rechazado':
        return Colors.red.shade50;
      default:
        return Colors.grey.shade100;
    }
  }

  String _getLabel() {
    switch (estado) {
      case 'aprobado':
        return 'Aprobado';
      case 'pendiente':
        return 'Pendiente';
      case 'rechazado':
        return 'Rechazado';
      default:
        return 'Desconocido';
    }
  }

  IconData _getIcon() {
    switch (estado) {
      case 'aprobado':
        return Icons.check_circle_outline_rounded;
      case 'pendiente':
        return Icons.pending_outlined;
      case 'rechazado':
        return Icons.cancel_outlined;
      default:
        return Icons.help_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _getColor().withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getIcon(), size: 16, color: _getColor()),
          const SizedBox(width: 6),
          Text(
            _getLabel(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _getColor(),
            ),
          ),
        ],
      ),
    );
  }
}
