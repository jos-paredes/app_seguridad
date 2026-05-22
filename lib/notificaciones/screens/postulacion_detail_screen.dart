import 'dart:io';
import 'dart:ui';

import 'package:app_seguridad/notificaciones/services/notification_service.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class PostulacionDetailScreen extends StatefulWidget {
  final String postulacionId;

  const PostulacionDetailScreen({super.key, required this.postulacionId});

  @override
  State<PostulacionDetailScreen> createState() =>
      _PostulacionDetailScreenState();
}

class _PostulacionDetailScreenState extends State<PostulacionDetailScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final NotificationService _notificationService = NotificationService();

  // Controladores
  final _experienciaCtrl = TextEditingController();
  final _referenciaCtrl = TextEditingController();
  final _telefonoReferenciaCtrl = TextEditingController();
  final _placaCtrl = TextEditingController();
  final _modeloCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  

  get photoUrl => _postulacionData!['photoUrl'];
  

  // Estados
  bool _tieneAuto = false;
  bool _isLoading = false;
  bool _isSaving = false;

  // Archivos de documentos

  Map<String, dynamic>? _postulacionData;
  File? _newProfilePhoto;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _loadPostulacion();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _experienciaCtrl.dispose();
    _referenciaCtrl.dispose();
    _telefonoReferenciaCtrl.dispose();
    _placaCtrl.dispose();
    _modeloCtrl.dispose();
    _colorCtrl.dispose();
    _descripcionCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPostulacion() async {
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('postulaciones')
          .doc(widget.postulacionId)
          .get();

      if (doc.exists) {
        setState(() {
          _postulacionData = doc.data();
          _experienciaCtrl.text = _postulacionData?['experienciaLaboral'] ?? '';
          _referenciaCtrl.text = _postulacionData?['nombreReferencia'] ?? '';
          _telefonoReferenciaCtrl.text =
              _postulacionData?['telefonoReferencia'] ?? '';
          _tieneAuto = _postulacionData?['tieneAuto'] ?? false;
          _placaCtrl.text = _postulacionData?['placa'] ?? '';
          _modeloCtrl.text = _postulacionData?['modeloVehiculo'] ?? '';
          _colorCtrl.text = _postulacionData?['colorVehiculo'] ?? '';
          _descripcionCtrl.text = _postulacionData?['descripcion'] ?? '';
        });
        _animationController.forward();
      }
    } catch (e) {
      _showError('Error al cargar la postulación: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }



  Future<void> _saveAdditionalData() async {
    if (!_formKey.currentState!.validate()) return;

    // Validar documentos requeridos


    setState(() => _isSaving = true);

    try {
      // ===============================
      // 1. Subir archivos
      // ===============================
      String? licenciaUrl;
      String? ciAnversoUrl;
      String? ciReversoUrl;
      String? antecedentesUrl;
      String? libretaUrl;
      List<String> certificadosUrls = [];

     
    

      // ===============================
      // 2. Generar guardiaId
      // ===============================
      final String guardiaId = generarGuardiaId(
        nombres: _postulacionData!['nombres'],
        apellidos: _postulacionData!['apellidos'],
        carnet: _postulacionData!['carnetIdentidad'].toString(),
      );

      // ===============================
      // 3. Actualizar POSTULACIÓN
      // ===============================
      final Map<String, dynamic> updateData = {
        'experienciaLaboral': _experienciaCtrl.text.trim(),
        'nombreReferencia': _referenciaCtrl.text.trim(),
        'telefonoReferencia': _telefonoReferenciaCtrl.text.trim(),
        'tieneAuto': _tieneAuto,
        'datosCompletados': true,
        'guardiaId': guardiaId,
        'estado': 'Aprobado',
        'fechaActualizacion': FieldValue.serverTimestamp(),
      };

      if (certificadosUrls.isNotEmpty) {
        final existentes = List<String>.from(
          _postulacionData?['certificadosUrls'] ?? [],
        );
        existentes.addAll(certificadosUrls);
        updateData['certificadosUrls'] = existentes;
      }

      if (_tieneAuto) {
        updateData['placa'] = _placaCtrl.text.trim();
        updateData['modeloVehiculo'] = _modeloCtrl.text.trim();
        updateData['colorVehiculo'] = _colorCtrl.text.trim();
      } else {
        updateData['placa'] = null;
        updateData['modeloVehiculo'] = null;
        updateData['colorVehiculo'] = null;
        updateData['licenciaUrl'] = null;
      }

      await FirebaseFirestore.instance
          .collection('postulaciones')
          .doc(widget.postulacionId)
          .update(updateData);

      // ===============================
      // 4. Actualizar USUARIO
      // ===============================
      final String userId = _postulacionData!['userId'];

      final Map<String, dynamic> userUpdateData = {
        'guardiaId': guardiaId,
        'experienciaLaboral': _experienciaCtrl.text.trim(),
        'nombreReferencia': _referenciaCtrl.text.trim(),
        'telefonoReferencia': _telefonoReferenciaCtrl.text.trim(),
        'tieneAuto': _tieneAuto,
        'postulacionId': widget.postulacionId,
        'perfilCompleto': true,
        'rol': 'Guardia',
        'fechaActualizacion': FieldValue.serverTimestamp(),
        'documentos': {
          'ciAnverso': ciAnversoUrl ?? _postulacionData?['ciAnversoUrl'],
          'ciReverso': ciReversoUrl ?? _postulacionData?['ciReversoUrl'],
          'antecedentes':
              antecedentesUrl ?? _postulacionData?['antecedentesUrl'],
          'libreta': libretaUrl ?? _postulacionData?['libretaUrl'],
          'certificados': updateData['certificadosUrls'] ?? [],
        },
      };

      if (_tieneAuto) {
        userUpdateData['vehiculo'] = {
          'placa': _placaCtrl.text.trim(),
          'modelo': _modeloCtrl.text.trim(),
          'color': _colorCtrl.text.trim(),
          'licenciaUrl': licenciaUrl ?? _postulacionData?['licenciaUrl'],
        };
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .set(userUpdateData, SetOptions(merge: true));

      // ===============================
      // 5. Notificación + UI
      // ===============================
      await _notificationService.marcarNotificacionComoLeidaPorPostulacion(
        widget.postulacionId,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Datos guardados exitosamente'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      _showError('Error al guardar: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.amber.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _viewImage(String? url, String title) {
    if (url == null) return;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const Center(child: CircularProgressIndicator());
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cerrar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  Future<void> _pickProfilePhoto() async {
  final picker = ImagePicker();
  
  // Mostrar opciones: Cámara o Galería
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) => Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Selecciona una opción',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.camera_alt, color: Colors.blue.shade600),
            ),
            title: const Text('Tomar foto'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.photo_library, color: Colors.purple.shade600),
            ),
            title: const Text('Elegir de galería'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );

  if (source == null) return;

  final XFile? image = await picker.pickImage(
    source: source,
    imageQuality: 80,
    maxWidth: 800,
    maxHeight: 800,
  );

  if (image != null) {
    setState(() => _newProfilePhoto = File(image.path));
    
    // Subir la foto automáticamente
    await _uploadProfilePhoto();
  }
}
Future<void> _uploadProfilePhoto() async {
  if (_newProfilePhoto == null) return;

  try {
    final userId = _postulacionData!['userId'];
    
    // Mostrar loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.amber),
        ),
      ),
    );

    // Subir a Firebase Storage
    final storageRef = FirebaseStorage.instance
        .ref()
        .child('profile_photos')
        .child('$userId.jpg');

    await storageRef.putFile(_newProfilePhoto!);
    final photoUrl = await storageRef.getDownloadURL();

    // Actualizar en Firestore - Usuario
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .update({'photoUrl': photoUrl});

    // Actualizar en Firestore - Postulación
    await FirebaseFirestore.instance
        .collection('postulaciones')
        .doc(widget.postulacionId)
        .update({'photoUrl': photoUrl});

    // Actualizar datos locales
    setState(() {
      _postulacionData!['photoUrl'] = photoUrl;
    });

    // Cerrar loading
    if (mounted) Navigator.pop(context);

    // Mostrar éxito
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Text('Foto de perfil actualizada exitosamente'),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  } catch (e) {
    // Cerrar loading si está abierto
    if (mounted) Navigator.pop(context);
    
    _showError('Error al subir la foto: $e');
  }
}

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: const Text('Detalles de Postulación'),
          backgroundColor: Colors.amber.shade600,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_postulacionData == null) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: const Text('Detalles de Postulación'),
          backgroundColor: Colors.amber.shade600,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('No se pudo cargar la postulación')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Detalles de Postulación',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBasicInfo(),
                    const SizedBox(height: 24),
                    _buildCVSection(),
                    const SizedBox(height: 24),
                    _buildAdditionalInfoForm(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
  final String guardiaIdPreview = generarGuardiaId(
    nombres: _postulacionData!['nombres'],
    apellidos: _postulacionData!['apellidos'],
    carnet: _postulacionData!['carnetIdentidad'].toString(),
  );
  final String? photoUrl = _postulacionData!['photoUrl'];

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      image: photoUrl != null && photoUrl.isNotEmpty
          ? DecorationImage(
              image: NetworkImage(photoUrl),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                Colors.black.withOpacity(0.4),
                BlendMode.darken,
              ),
            )
          : null,
      color: Colors.grey.shade300,
    ),
    child: Column(
      children: [
        // Avatar circular con botón de cámara
        GestureDetector(
          onTap: _pickProfilePhoto,
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(4.0),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  backgroundImage: _newProfilePhoto != null
                      ? FileImage(_newProfilePhoto!)
                      : (photoUrl != null && photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl) as ImageProvider
                          : null),
                  child: photoUrl == null || photoUrl.isEmpty
                      ? const Icon(Icons.person, size: 50, color: Colors.grey)
                      : null,
                ),
              ),
              // Botón de cámara
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.amber.shade600,
                        Colors.amber.shade700,
                      ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Nombre con fondo semitransparente
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${_postulacionData!['nombres']} ${_postulacionData!['apellidos']}',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
        ),

        const SizedBox(height: 12),

        // Estado
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange.shade600.withOpacity(0.9),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 5,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Text(
            guardiaIdPreview,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
        ),
      ],
    ),
  );
}

  Widget _buildBasicInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Información Básica', Icons.info_outline),
        const SizedBox(height: 16),
        _buildInfoCard([
          _buildInfoRow(
            Icons.email,
            'Correo',
            _postulacionData!['telefono'] ?? 'N/A',
          ),
          _buildInfoRow(
            Icons.badge,
            'CI',
            '${_postulacionData!['carnetIdentidad']} ${_postulacionData!['extension']}',
          ),
          if (_postulacionData!['complemento'] != null)
            _buildInfoRow(
              Icons.add_circle_outline,
              'Complemento',
              _postulacionData!['complemento'],
            ),
        ]),
      ],
    );
  }

  Widget _buildCVSection() {
    final cvUrl = _postulacionData!['cvUrl'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Hoja de Vida', Icons.description_outlined),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => _viewImage(cvUrl, 'Hoja de Vida'),
          child: Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.blue.shade300, width: 2),
              borderRadius: BorderRadius.circular(16),
              color: Colors.blue.shade50,
            ),
            child: cvUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      children: [
                        Image.network(
                          cvUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.zoom_in,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.description,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Hoja de Vida no disponible',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }






  Widget _buildAdditionalInfoForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            'Información Adicional',
            Icons.assignment_outlined,
          ),
          const SizedBox(height: 16),

          _buildLabel('Experiencia laboral previa'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _descripcionCtrl,
            hintText: 'Describe tu experiencia laboral en seguridad',
            maxLines: 4,
            validator: (v) => v == null || v.isEmpty ? 'Campo requerido' : null,
          ),
          const SizedBox(height: 20),

          _buildSectionTitle('Referencias', Icons.contact_phone_outlined),
          const SizedBox(height: 16),

          _buildLabel('Nombre completo de referencia'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _referenciaCtrl,
            hintText: 'Ej: Juan Pérez',
            prefixIcon: Icons.person_outline,
            validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
          ),
          const SizedBox(height: 16),

          _buildLabel('Teléfono de referencia'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _telefonoReferenciaCtrl,
            hintText: '+591 70000000',
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
          ),
          const SizedBox(height: 24),

          _buildSectionTitle('Vehículo', Icons.directions_car_outlined),
          const SizedBox(height: 16),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: CheckboxListTile(
              title: const Text(
                '¿Tienes vehículo propio?',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Marca esta opción si cuentas con auto',
                style: TextStyle(fontSize: 12),
              ),
              value: _tieneAuto,
              activeColor: Colors.amber.shade600,
              onChanged: (value) {
                setState(() {
                  _tieneAuto = value ?? false;
                  if (!_tieneAuto) {
                    _placaCtrl.clear();
                    _modeloCtrl.clear();
                    _colorCtrl.clear();
                  }
                });
              },
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ),

          if (_tieneAuto) ...[
            const SizedBox(height: 20),

            _buildLabel('Placa del vehículo'),
            const SizedBox(height: 8),
            _buildTextField(
              controller: _placaCtrl,
              hintText: 'Ej: 1234-ABC',
              prefixIcon: Icons.pin_outlined,
              textCapitalization: TextCapitalization.characters,
              validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
            ),
            const SizedBox(height: 16),

            _buildLabel('Modelo del vehículo'),
            const SizedBox(height: 8),
            _buildTextField(
              controller: _modeloCtrl,
              hintText: 'Ej: Toyota Corolla 2020',
              prefixIcon: Icons.car_rental,
              validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
            ),
            const SizedBox(height: 16),

            _buildLabel('Color del vehículo'),
            const SizedBox(height: 8),
            _buildTextField(
              controller: _colorCtrl,
              hintText: 'Ej: Blanco',
              prefixIcon: Icons.palette_outlined,
              validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
            ),
            
          ],

          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveAdditionalData,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
                disabledBackgroundColor: Colors.grey.shade300,
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.save_outlined, size: 20),
                        SizedBox(width: 12),
                        Text(
                          'Guardar Información',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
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

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Text(
            '$label:',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.grey.shade700,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    IconData? prefixIcon,
    TextInputType? keyboardType,
    int maxLines = 1,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(fontSize: 14, color: Colors.grey.shade400),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: Colors.grey.shade400, size: 20)
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.amber.shade600, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.amber.shade300, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.amber.shade600, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      validator: validator,
    );
  }

  String generarGuardiaId({
    required String nombres,
    required String apellidos,
    required String carnet,
  }) {
    final String inicialNombre = nombres.trim().isNotEmpty
        ? nombres.trim()[0].toUpperCase()
        : 'X';

    final String inicialApellido = apellidos.trim().isNotEmpty
        ? apellidos.trim()[0].toUpperCase()
        : 'X';

    final String carnetInvertido = carnet.split('').reversed.join();

    return '$inicialNombre$inicialApellido-G$carnetInvertido';
  }
}
