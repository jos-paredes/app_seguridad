import 'package:app_seguridad/admin_chats_screen.dart';
import 'package:app_seguridad/auth/models/user_model.dart';
import 'package:app_seguridad/chat_scree.dart';
import 'package:app_seguridad/guard/screens/contratos.dart';
import 'package:app_seguridad/guard/screens/mensajes_guardia_screen.dart';
import 'package:app_seguridad/notificaciones/screens/notificaciones_admin_screen.dart';
import 'package:app_seguridad/notificaciones/screens/notificaciones_general_screen.dart';
import 'package:app_seguridad/notificaciones/screens/notificaciones_guardia_screen.dart';
import 'package:flutter/material.dart';

class HomeDrawer extends StatelessWidget {
  final AppUser? currentUser;

  final bool isUserLoggedIn;
  final String? userName;
  final String? userEmail;
  final String? userPhoto;
  final String? userRole;
  final VoidCallback onLogout;
  final VoidCallback onLoginTap;
  final VoidCallback onPostulateTap;
  final String? guardiaId;

  const HomeDrawer({
    super.key,
    required this.isUserLoggedIn,
    required this.currentUser,
    this.userName,
    this.userEmail,
    this.userPhoto,
    this.userRole,
    this.guardiaId,
    required this.onLogout,
    required this.onLoginTap,
    required this.onPostulateTap,
  });
  @override
  Widget build(BuildContext context) {
    final bool hasPhoto = userPhoto != null && userPhoto!.trim().isNotEmpty;
    return Drawer(
      child: Column(
        children: [
          // Header del drawer
          Container(
            padding: EdgeInsets.fromLTRB(
              24,
              MediaQuery.of(context).padding.top + 24,
              24,
              24,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.amber.shade600, Colors.amber.shade700],
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Menú',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                if (isUserLoggedIn) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          image: hasPhoto
                              ? DecorationImage(
                                  image: NetworkImage(userPhoto!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: !hasPhoto
                            ? const Icon(
                                Icons.person,
                                size: 30,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName ?? 'Usuario',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              userEmail ?? '',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.9),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Contenido del drawer
          Expanded(
            child: isUserLoggedIn
                ? _buildLoggedInMenu(context)
                : _buildLoggedOutMenu(context),
          ),

          // Footer con botón de guardia
          if (userRole == 'General')
            Container(
              padding: const EdgeInsets.all(24),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.amber.shade50, Colors.amber.shade100],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amber.shade200, width: 1),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 32,
                      color: Colors.amber.shade600,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '¿Quieres ser guardia?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Únete a nuestro equipo',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.amber.shade600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onPostulateTap();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Postularme ahora',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (userRole == 'Guardia')
            Container(
              padding: const EdgeInsets.all(16), // Reducido de 24
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.amber.shade600, Colors.amber.shade700],
                  ),
                  borderRadius: BorderRadius.circular(16), // Reducido de 20
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.shade300.withOpacity(0.5),
                      blurRadius: 15, // Reducido de 20
                      offset: const Offset(0, 6), // Reducido de 8
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Patrón de fondo más pequeño
                    Positioned(
                      top: -10, // Reducido
                      right: -10, // Reducido
                      child: Container(
                        width: 80, // Reducido
                        height: 80, // Reducido
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -20, // Reducido
                      left: -20, // Reducido
                      child: Container(
                        width: 70, // Reducido
                        height: 70, // Reducido
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),

                    // Contenido principal
                    Padding(
                      padding: const EdgeInsets.all(16), // Reducido de 24
                      child: Column(
                        mainAxisSize: MainAxisSize
                            .min, // Importante: hace que el Column ocupe solo el espacio necesario
                        children: [
                          // Badge más compacto
                          const SizedBox(height: 12), // Reducido
                          // Títulos más compactos
                          Text(
                            'Felicidades, eres un',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14, // Reducido
                              color: Colors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2), // Reducido
                          Text(
                            'Guardia Oficial',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22, // Reducido
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.2,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withOpacity(0.2),
                                  offset: const Offset(0, 1), // Reducido
                                  blurRadius: 3, // Reducido
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16), // Reducido
                          // Separador más fino
                          Container(
                            width: 50, // Reducido
                            height: 2, // Reducido
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),

                          const SizedBox(height: 16), // Reducido
                          // Código de guardia más compacto
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16), // Reducido
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(
                                12,
                              ), // Reducido
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8, // Reducido
                                  offset: const Offset(0, 3), // Reducido
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'CÓDIGO DE GUARDIA', // Texto más corto
                                  style: TextStyle(
                                    fontSize: 10, // Reducido
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade600,
                                    letterSpacing: 1.2, // Reducido
                                  ),
                                ),
                                const SizedBox(height: 8), // Reducido
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(
                                        6,
                                      ), // Reducido
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.amber.shade600,
                                            Colors.amber.shade700,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          6,
                                        ), // Reducido
                                      ),
                                      child: Icon(
                                        Icons.badge_rounded,
                                        color: Colors.white,
                                        size: 13, // Reducido
                                      ),
                                    ),
                                    const SizedBox(width: 8), // Reducido
                                    Text(
                                      guardiaId!,
                                      style: TextStyle(
                                        fontSize: 15, // Reducido
                                        fontWeight: FontWeight.w900,
                                        color: Colors.amber.shade700,
                                        letterSpacing: 1.5, // Reducido
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8), // Reducido
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ), // Reducido
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(
                                      6,
                                    ), // Reducido
                                    border: Border.all(
                                      color: Colors.green.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.verified_rounded,
                                        color: Colors.green.shade700,
                                        size: 14,
                                      ), // Reducido
                                      const SizedBox(width: 4), // Reducido
                                      Text(
                                        'Verificado',
                                        style: TextStyle(
                                          fontSize: 11, // Reducido
                                          fontWeight: FontWeight.w600,
                                          color: Colors.green.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoggedInMenu(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        // 🔐 OPCIÓN POR ROL
        if (userRole == 'Administrador')
          _buildMenuItem(Icons.dashboard_outlined, 'Panel', () {}),

        if (userRole == 'Guardia')
          _buildMenuItem(
            Icons.assignment_outlined,
            'Contratos',
            () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ContratosScreen(currentUser: currentUser!),
                ),
              );
            },
            iconColor: Colors.blue.shade700, // 👈 COLOR AQUÍ
          ),

        _buildMenuItem(
          Icons.message,
          'Mensajes',
          () {
            Navigator.pop(context);

            if (userRole == 'Administrador') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdminChatsScreen(currentUser: currentUser!),
                ),
              );
            } else if (userRole == 'Guardia') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MensajesGuardiaScreen(),
                ),
              );
            } else if (userRole == 'General') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatsScreen(currentUser: currentUser!),
                ),
              );
            }
          },
          iconColor: (userRole == 'Administrador' || userRole == 'General')
              ? Colors.green.shade600
              : null, // Guardia usa color por defecto
        ),

        _buildMenuItem(
          Icons.campaign,
          'Notificaciones',
          () {
            Navigator.pop(context);

            if (userRole == 'Administrador') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificacionesAdminScreen(),
                ),
              );
            } else if (userRole == 'Guardia') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificacionesGuardiaScreen(),
                ),
              );
            } else if (userRole == 'General') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificacionesGeneralScreen(),
                ),
              );
            }
          },
          iconColor: userRole == 'Administrador'
              ? Colors.red.shade600
              : userRole == 'General'
              ? Colors.red.shade600
              : null, // Guardia usa color por defecto
        ),
        _buildMenuItem(Icons.favorite_outline, 'Favoritos', () {}),
        _buildMenuItem(Icons.history, 'Historial', () {}),
        _buildMenuItem(Icons.help_outline, 'Ayuda y soporte', () {}),
        const Divider(height: 32),
        _buildMenuItem(Icons.logout, 'Cerrar sesión', () {
          Navigator.pop(context);
          onLogout();
        }, isDestructive: true),
      ],
    );
  }

  Widget _buildLoggedOutMenu(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        Icon(Icons.lock_outline, size: 64, color: Colors.grey.shade400),
        const SizedBox(height: 16),
        Text(
          'Inicia sesión',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Accede a todas las funciones',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onLoginTap();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.amber.shade600,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: const Text(
            'Iniciar sesión',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildMenuItem(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isDestructive = false,
    Color? iconColor, // 🔥 NUEVO
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color:
            iconColor ??
            (isDestructive ? Colors.amber.shade600 : Colors.grey.shade700),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: isDestructive ? Colors.amber.shade600 : Colors.grey.shade800,
        ),
      ),
      onTap: onTap,
      trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
    );
  }
}
