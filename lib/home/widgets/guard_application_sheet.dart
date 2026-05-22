import 'package:app_seguridad/auth/models/user_model.dart';
import 'package:app_seguridad/guard/services/guard_application_service.dart';
import 'package:app_seguridad/widgets/custom_alert_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class GuardApplicationSheet extends StatefulWidget {
  final AppUser user;
  const GuardApplicationSheet({super.key, required this.user});

  @override
  State<GuardApplicationSheet> createState() => _GuardApplicationSheetState();
}

class _GuardApplicationSheetState extends State<GuardApplicationSheet> {
  @override
  void initState() {
    super.initState();

    final user = widget.user;

    _nombresCtrl.text = user.nombre;
    _apellidosCtrl.text = user.apellido;

    if (user.email.isNotEmpty) {
      final parts = user.email.split(' ');
      if (parts.length == 2) {
        _selectedCountryCode = parts[0];
        _telefonoCtrl.text = parts[1];
      } else {
        _telefonoCtrl.text = user.email;
      }
    }

    if (user.carnetIdentidad != null) {
      _ciCtrl.text = user.carnetIdentidad!;
    }

    if (user.extension != null) {
      _selectedExtension = user.extension!;
    }

    if (user.complemento != null && user.complemento!.isNotEmpty) {
      _tieneComplemento = true;
      _complementoCtrl.text = user.complemento!;
    }
  }

  final _formKey = GlobalKey<FormState>();
  final _nombresCtrl = TextEditingController();
  final _apellidosCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _ciCtrl = TextEditingController();
  final _complementoCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();

  final GuardApplicationService _service = GuardApplicationService();

  String _selectedCountryCode = '';
  String _selectedExtension = 'LP';
  bool _tieneComplemento = false;
  File? _cvFile;
  File? _profilePhoto; // 📸 NUEVA VARIABLE
  bool _isLoading = false;

  final bool _lockUserData = true;

  final List<String> _extensions = [
    'LP', 'CB', 'SC', 'OR', 'PT', 'TJ', 'CH', 'BE', 'PD',
  ];

  @override
  void dispose() {
    _nombresCtrl.dispose();
    _apellidosCtrl.dispose();
    _telefonoCtrl.dispose();
    _ciCtrl.dispose();
    _complementoCtrl.dispose();
    _descripcionCtrl.dispose();
    super.dispose();
  }

  // 📸 SELECTOR DE FOTO DE PERFIL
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
      setState(() => _profilePhoto = File(image.path));
    }
  }

  Future<void> _pickCV() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() => _cvFile = File(image.path));
    }
  }

  Future<void> _submitApplication() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    if (_cvFile == null) {
      CustomAlertDialog.show(
        context,
        type: AlertType.warning,
        title: 'Hoja de Vida Requerida',
        message:
            'Por favor selecciona una foto de tu hoja de vida para continuar con la postulación.',
        buttonText: 'Entendido',
      );
      return;
    }

    if (_profilePhoto == null) {
      CustomAlertDialog.show(
        context,
        type: AlertType.warning,
        title: 'Foto de Perfil Requerida',
        message:
            'Por favor selecciona una foto de perfil para continuar con la postulación.',
        buttonText: 'Entendido',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null) {
        CustomAlertDialog.show(
          context,
          type: AlertType.error,
          title: 'Sesión inválida',
          message: 'Tu sesión expiró. Inicia sesión nuevamente.',
          buttonText: 'Aceptar',
        );
        return;
      }

      final userId = firebaseUser.uid;
      final postulacionId = FirebaseFirestore.instance
          .collection('postulaciones')
          .doc()
          .id;

      // 📤 SUBIR CV
      final cvUrl = await _service.uploadCV(_cvFile!);
      
      // 📤 SUBIR FOTO DE PERFIL
      final photoUrl = await _service.uploadProfilePhoto(_profilePhoto!, userId);

      // 📝 GUARDAR POSTULACIÓN
      await _service.submitApplication(
        postulacionId: postulacionId,
        userId: userId,
        nombres: _nombresCtrl.text.trim(),
        apellidos: _apellidosCtrl.text.trim(),
        telefono: '$_selectedCountryCode ${_telefonoCtrl.text.trim()}',
        carnetIdentidad: _ciCtrl.text.trim(),
        complemento: _tieneComplemento ? _complementoCtrl.text.trim() : null,
        extension: _selectedExtension,
        descripcion: _descripcionCtrl.text.trim(),
        cvUrl: cvUrl,
        photoUrl: photoUrl,
      );

      // 🔄 ACTUALIZAR FOTO EN EL PERFIL DEL USUARIO
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({
        'photoUrl': photoUrl,
      });

      if (mounted) {
        Navigator.pop(context);
        CustomAlertDialog.show(
          context,
          type: AlertType.success,
          title: '¡Postulación Enviada!',
          message:
              'Tu postulación ha sido enviada con éxito.\n\n'
              'Código de postulación:\n'
              '$postulacionId\n\n'
              'Guarda este código para futuras consultas. '
              'Tu solicitud se encuentra en revisión.',
          buttonText: 'Perfecto',
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);

      if (e.toString().contains('CI_ALREADY_EXISTS')) {
        CustomAlertDialog.show(
          context,
          type: AlertType.info,
          title: 'Postulación Existente',
          message:
              'Ya realizaste una postulación previamente. Por favor espera el contacto de nuestro equipo para la entrevista.',
          buttonText: 'Entendido',
        );
      } else {
        CustomAlertDialog.show(
          context,
          type: AlertType.error,
          title: 'Error al Enviar',
          message:
              'Ocurrió un error al procesar tu postulación: ${e.toString()}',
          buttonText: 'Reintentar',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.95,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // Contenido scrolleable
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.amber.shade50,
                            Colors.amber.shade100.withOpacity(0.5),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.amber.shade200.withOpacity(0.5),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.shield,
                              color: Colors.amber.shade600,
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Postúlate como Guardia',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Completa el formulario con tus datos',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // 📸 SECCIÓN DE FOTO DE PERFIL
                    _buildSectionTitle('Foto de Perfil', Icons.account_circle),
                    const SizedBox(height: 16),
                    Center(
                      child: GestureDetector(
                        onTap: _pickProfilePhoto,
                        child: Stack(
                          children: [
                            Container(
                              width: 150,
                              height: 150,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _profilePhoto != null
                                      ? Colors.green.shade400
                                      : Colors.grey.shade300,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 15,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: _profilePhoto != null
                                    ? Image.file(
                                        _profilePhoto!,
                                        fit: BoxFit.cover,
                                      )
                                    : widget.user.photoUrl != null
                                        ? Image.network(
                                            widget.user.photoUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return _buildPlaceholderAvatar();
                                            },
                                          )
                                        : _buildPlaceholderAvatar(),
                              ),
                            ),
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
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        _profilePhoto != null
                            ? 'Foto seleccionada'
                            : 'Toca para ${widget.user.photoUrl != null ? 'cambiar' : 'agregar'} foto',
                        style: TextStyle(
                          fontSize: 13,
                          color: _profilePhoto != null
                              ? Colors.green.shade700
                              : Colors.grey.shade600,
                          fontWeight: _profilePhoto != null
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Información Personal
                    _buildSectionTitle('Información Personal', Icons.person_outline),
                    const SizedBox(height: 16),

                    _buildLabel('Nombres'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _nombresCtrl,
                      hintText: 'Ej: Juan Carlos',
                      prefixIcon: Icons.badge_outlined,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor ingresa tus nombres';
                        }
                        return null;
                      },
                      readOnly: _lockUserData,
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Apellidos'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _apellidosCtrl,
                      hintText: 'Ej: Pérez González',
                      prefixIcon: Icons.badge_outlined,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor ingresa tus apellidos';
                        }
                        return null;
                      },
                      readOnly: _lockUserData,
                    ),
                    const SizedBox(height: 24),

                    // Contacto
                    _buildSectionTitle('Contacto', Icons.phone_outlined),
                    const SizedBox(height: 16),

                    _buildLabel('Correo'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _telefonoCtrl,
                      hintText: 'postulante@dominio.com',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Ingresa tu correo';
                        }
                        return null;
                      },
                      readOnly: _lockUserData,
                    ),
                    const SizedBox(height: 24),

                    // Documentación
                    _buildSectionTitle('Documentación', Icons.assignment_outlined),
                    const SizedBox(height: 16),

                    _buildLabel('Carnet de Identidad'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: _buildTextField(
                            controller: _ciCtrl,
                            hintText: 'Número de CI',
                            prefixIcon: Icons.credit_card,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Ingresa tu CI';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.grey.shade300,
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              color: Colors.white,
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedExtension,
                                isExpanded: true,
                                items: _extensions.map((ext) {
                                  return DropdownMenuItem(
                                    value: ext,
                                    child: Text(
                                      ext,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) =>
                                    setState(() => _selectedExtension = value!),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Checkbox complemento
                    InkWell(
                      onTap: () {
                        setState(() {
                          _tieneComplemento = !_tieneComplemento;
                          if (!_tieneComplemento) _complementoCtrl.clear();
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Checkbox(
                              value: _tieneComplemento,
                              activeColor: Colors.amber.shade600,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              onChanged: (value) {
                                setState(() {
                                  _tieneComplemento = value ?? false;
                                  if (!_tieneComplemento) _complementoCtrl.clear();
                                });
                              },
                            ),
                            const Text(
                              'Mi CI tiene complemento',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black87,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (_tieneComplemento) ...[
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _complementoCtrl,
                        hintText: 'Ej: 1A',
                        prefixIcon: Icons.add_circle_outline,
                        inputFormatters: [LengthLimitingTextInputFormatter(3)],
                        validator: (value) {
                          if (_tieneComplemento &&
                              (value == null || value.isEmpty)) {
                            return 'Ingresa el complemento';
                          }
                          return null;
                        },
                        readOnly: _lockUserData,
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Sobre ti
                    _buildSectionTitle('Sobre Ti', Icons.description_outlined),
                    const SizedBox(height: 16),

                    _buildLabel('Descripción personal'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descripcionCtrl,
                      maxLines: 6,
                      maxLength: 200,
                      decoration: InputDecoration(
                        hintText:
                            'Cuéntanos sobre tu experiencia en seguridad, habilidades, certificaciones y por qué quieres ser guardia...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade400,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.grey.shade300,
                            width: 1.5,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.grey.shade300,
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.amber.shade600,
                            width: 2,
                          ),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        counterStyle: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Por favor ingresa una descripción';
                        }
                        final wordCount = value.trim().split(RegExp(r'\s+')).length;
                        if (wordCount < 10) {
                          return 'La descripción debe tener al menos 10 palabras';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // CV
                    _buildSectionTitle('Documentación', Icons.upload_file_outlined),
                    const SizedBox(height: 16),

                    _buildLabel('Hoja de vida escaneado'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _pickCV,
                      child: Container(
                        width: double.infinity,
                        height: 220,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: _cvFile != null
                                ? Colors.green.shade400
                                : Colors.grey.shade300,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          color: _cvFile != null
                              ? Colors.green.shade50
                              : Colors.grey.shade50,
                        ),
                        child: _cvFile != null
                            ? Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Image.file(
                                      _cvFile!,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                    ),
                                  ),
                                  Positioned(
                                    top: 12,
                                    right: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade600,
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.2),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.check_circle,
                                              color: Colors.white, size: 16),
                                          SizedBox(width: 6),
                                          Text(
                                            'Hoja de Vida cargado',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Icons.cloud_upload_outlined,
                                      size: 48,
                                      color: Colors.grey.shade400,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Toca para subir tu hoja de vida',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'JPG, PNG • Máx. 5MB',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Botón Enviar
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submitApplication,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber.shade600,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                          disabledBackgroundColor: Colors.grey.shade300,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.send, size: 20),
                                  SizedBox(width: 12),
                                  Text(
                                    'Enviar Postulación',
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderAvatar() {
    return Container(
      color: Colors.grey.shade200,
      child: Icon(
        Icons.person,
        size: 70,
        color: Colors.grey.shade400,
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
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      enabled: !readOnly,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(fontSize: 14, color: Colors.grey.shade400),
        prefixIcon: prefixIcon != null
            ? Icon(
                prefixIcon,
                color: readOnly ? Colors.grey.shade500 : Colors.grey.shade400,
                size: 20,
              )
            : null,
        filled: true,
        fillColor: readOnly ? Colors.grey.shade100 : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.amber.shade600, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      validator: readOnly ? null : validator,
    );
  }
}