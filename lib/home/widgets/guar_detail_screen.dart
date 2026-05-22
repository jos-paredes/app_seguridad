import 'package:app_seguridad/auth/models/user_model.dart';
import 'package:app_seguridad/user/screens/mensajes_general_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'dart:math';

class GuardDetailScreen extends StatefulWidget {
  final AppUser user;
  final AppUser currentUser; // El usuario que está usando la app

  const GuardDetailScreen({
    super.key,
    required this.user,
    required this.currentUser,
  });

  @override
  State<GuardDetailScreen> createState() => _GuardDetailScreenState();
}

class _GuardDetailScreenState extends State<GuardDetailScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  double _imageOpacity = 1.0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Datos generados aleatoriamente
  late List<String> _idiomas;
  late String _experiencia;
  late List<String> _especialidades;
  late List<String> _certificaciones;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _generateRandomData();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  void _generateRandomData() {
    final random = Random();

    // Idiomas aleatorios (1-3)
    final idiomasDisponibles = ['Español', 'Inglés', 'Aymara', 'Quechua'];
    final numIdiomas = random.nextInt(3) + 1; // 1 a 3 idiomas
    _idiomas = [];
    while (_idiomas.length < numIdiomas) {
      final idioma =
          idiomasDisponibles[random.nextInt(idiomasDisponibles.length)];
      if (!_idiomas.contains(idioma)) {
        _idiomas.add(idioma);
      }
    }

    // Experiencia
    final aniosExp = [3, 5, 7, 8, 10, 12];
    _experiencia =
        '${aniosExp[random.nextInt(aniosExp.length)]} años de experiencia';

    // Especialidades
    final especialidadesDisponibles = [
      'Seguridad VIP',
      'Eventos Corporativos',
      'Seguridad Residencial',
      'Escoltas',
      'Seguridad Nocturna',
      'Patrullaje',
      'Control de Acceso',
    ];
    _especialidades = [];
    final numEsp = random.nextInt(3) + 2; // 2 a 4 especialidades
    while (_especialidades.length < numEsp) {
      final esp =
          especialidadesDisponibles[random.nextInt(
            especialidadesDisponibles.length,
          )];
      if (!_especialidades.contains(esp)) {
        _especialidades.add(esp);
      }
    }

    // Certificaciones
    final certificacionesDisponibles = [
      'Certificado en Seguridad Privada',
      'Primeros Auxilios',
      'Manejo Defensivo',
      'Defensa Personal',
      'Control de Incendios',
      'Gestión de Riesgos',
    ];
    _certificaciones = [];
    final numCert = random.nextInt(2) + 2; // 2 a 3 certificaciones
    while (_certificaciones.length < numCert) {
      final cert =
          certificacionesDisponibles[random.nextInt(
            certificacionesDisponibles.length,
          )];
      if (!_certificaciones.contains(cert)) {
        _certificaciones.add(cert);
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final offset = _scrollController.offset;
    setState(() {
      _imageOpacity = (1.0 - (offset / 300)).clamp(0.0, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Imagen de fondo con efecto parallax
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: screenHeight * 0.5,
            child: Opacity(
              opacity: _imageOpacity,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black, Colors.black.withOpacity(0.7)],
                  ),
                ),
                child:
                    widget.user.photoUrl != null &&
                        widget.user.photoUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: widget.user.photoUrl!,
                        fit: BoxFit.cover,
                        fadeInDuration: const Duration(milliseconds: 200),
                        placeholder: (context, url) => Container(
                          color: Colors.black,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) =>
                            _buildDefaultImage(),
                      )
                    : _buildDefaultImage(),
              ),
            ),
          ),

          // Contenido scrolleable
          DraggableScrollableSheet(
            initialChildSize: 0.6,
            minChildSize: 0.6,
            maxChildSize: 0.95,
            builder: (context, scrollController) {
              return FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                  ),
                  child: CustomScrollView(
                    controller: scrollController,
                    slivers: [_buildHandle(), _buildContent()],
                  ),
                ),
              );
            },
          ),

          // Botón cerrar
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 30,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back,
                  color: Colors.black87,
                  size: 22,
                ),
              ),
            ),
          ),
          // Botón contactar
          if (widget.currentUser.rol == 'General')
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              right: 20,
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MensajesGeneralScreen(
                      guardia: widget.user,
                      currentUser: widget.currentUser,
                    ),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.phone,
                    color: Colors.black87,
                    size: 22,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDefaultImage() {
    return Container(
      color: Colors.grey.shade900,
      child: Icon(Icons.person, size: 100, color: Colors.grey.shade700),
    );
  }

  Widget _buildHandle() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          _buildHeader(),
          const SizedBox(height: 24),
          _buildQuickInfo(),
          const SizedBox(height: 24),
          _buildContactInfo(),
          const SizedBox(height: 24),
          _buildIdiomas(),
          const SizedBox(height: 24),
          _buildAbout(),
          const SizedBox(height: 24),
          _buildEspecialidades(),
          const SizedBox(height: 24),
          if (widget.user.tieneAuto == true) ...[
            _buildVehicleInfo(),
            const SizedBox(height: 24),
          ],
          _buildCertificaciones(),

          const SizedBox(height: 40),
        ]),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.user.guardiaId ?? 'ID no asignado',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  if (widget.user.isVip) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.amber.shade400,
                            Colors.orange.shade600,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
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
                          Icon(Icons.verified, color: Colors.white, size: 16),
                          const SizedBox(width: 4),
                          const Text(
                            'VIP',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.amber.shade400,
                            Colors.orange.shade500,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.amber.shade200,
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, size: 18, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            widget.user.calificacion ?? '5.0',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: Colors.amber.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.user.ciudad ?? 'No especificado',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickInfo() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _buildInfoChip(Icons.work_outline, _experiencia, Colors.blue),
        if (widget.user.tieneAuto == true)
          _buildInfoChip(Icons.directions_car, 'Con vehículo', Colors.green),
        _buildInfoChip(Icons.shield_outlined, 'Certificado', Colors.purple),
      ],
    );
  }

  Widget _buildInfoChip(IconData icon, String text, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color.shade700),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _buildContactRow(Icons.phone, 'Correo', widget.user.email),
          if (widget.user.nombreReferencia != null) ...[
            const Divider(height: 24),
            _buildContactRow(
              Icons.person_outline,
              'Referencia',
              widget.user.nombreReferencia!,
            ),
          ],
          if (widget.user.telefonoReferencia != null) ...[
            const SizedBox(height: 8),
            _buildContactRow(
              Icons.phone_outlined,
              'Tel. Referencia',
              widget.user.telefonoReferencia!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContactRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: Colors.amber.shade600),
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
                style: const TextStyle(
                  fontSize: 15,
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIdiomas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Idiomas', Icons.language),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _idiomas.map((idioma) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.indigo.shade200),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 16,
                    color: Colors.indigo.shade600,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    idioma,
                    style: TextStyle(
                      color: Colors.indigo.shade700,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAbout() {
    final descripcion =
        widget.user.descripcion ??
        'Guardia profesional con experiencia en seguridad privada, comprometido con la protección y el bienestar de las personas.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Acerca de', Icons.info_outline),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Text(
            descripcion,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey.shade700,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEspecialidades() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Especialidades', Icons.star_border),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _especialidades.map((especialidad) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.amber.shade50, Colors.orange.shade50],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Text(
                especialidad,
                style: TextStyle(
                  color: Colors.amber.shade700,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildVehicleInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Vehículo', Icons.directions_car),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green.shade50, Colors.teal.shade50],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green.shade200),
          ),
          child: Column(
            children: [
              _buildVehicleRow(Icons.tag, 'Placa', widget.user.placa ?? 'N/A'),
              const SizedBox(height: 12),
              _buildVehicleRow(
                Icons.car_rental,
                'Modelo',
                widget.user.modeloVehiculo ?? 'N/A',
              ),
              const SizedBox(height: 12),
              _buildVehicleRow(
                Icons.palette,
                'Color',
                widget.user.colorVehiculo ?? 'N/A',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.green.shade700),
        const SizedBox(width: 12),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: Colors.green.shade900,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  Widget _buildCertificaciones() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Certificaciones', Icons.workspace_premium),
        const SizedBox(height: 12),
        ..._certificaciones.map((cert) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.green.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.shade100,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.verified,
                      size: 20,
                      color: Colors.green.shade600,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      cert,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: Colors.amber.shade600),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
