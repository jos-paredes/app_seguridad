import 'package:flutter/material.dart';

class HomeHeader extends StatelessWidget {
  final VoidCallback onMenuTap;
  final VoidCallback onSortTap;
  final String? currentSort;

  const HomeHeader({
    super.key,
    required this.onMenuTap,
    required this.onSortTap,
    this.currentSort,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.amber.shade500,
            Colors.amber.shade600,
            Colors.amber.shade700,
          ],
        ),
      ),
      child: Stack(
        children: [
          // Overlay sutil para suavizar
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withOpacity(0.05),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Contenido del header
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Fila superior con título y botones
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Contenido de texto
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Badge premium
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_rounded,
                                    color: Colors.amber.shade200,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Servicio Certificado',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white.withOpacity(0.95),
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Título principal
                            Text(
                              'Tu Yunta Preste',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: -0.8,
                                height: 1.1,
                              ),
                            ),
                            
                            const SizedBox(height: 8),
                            
                            // Descripción
                            Text(
                              'Guardias de seguridad profesionales\ncon la mejor certificación',
                              style: TextStyle(
                                fontSize: 14.5,
                                color: Colors.white.withOpacity(0.88),
                                fontWeight: FontWeight.w400,
                                height: 1.5,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 16),

                      // Botones de acción
                      Column(
                        children: [
                          _buildActionButton(
                            icon: Icons.sort_rounded,
                            onTap: onSortTap,
                            badge: currentSort != null
                                ? _getSortAbbreviation(currentSort!)
                                : null,
                          ),
                          const SizedBox(height: 10),
                          _buildActionButton(
                            icon: Icons.menu_rounded,
                            onTap: onMenuTap,
                          ),
                        ],
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Badges de información
                  Row(
                    children: [
                      _buildInfoBadge(
                        icon: Icons.shield_rounded,
                        text: 'Certificados',
                        color: Color(0xFF81C784),
                      ),
                      const SizedBox(width: 8),
                      _buildInfoBadge(
                        icon: Icons.access_time_rounded,
                        text: '24/7',
                        color: Color(0xFF64B5F6),
                      ),
                      const SizedBox(width: 8),
                      _buildInfoBadge(
                        icon: Icons.star_rounded,
                        text: '4.9★',
                        color: Colors.amber.shade200,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    String? badge,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                icon,
                color: Colors.amber.shade700,
                size: 22,
              ),
              if (badge != null)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade600,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.shade600.withOpacity(0.3),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoBadge({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.18),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.95),
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  String _getSortAbbreviation(String sortType) {
    switch (sortType) {
      case 'nombre':
        return 'A-Z';
      case 'vip':
        return 'VIP';
      case 'ciudad':
        return 'CIU';
      case 'fecha':
        return 'NEW';
      default:
        return '•';
    }
  }
}