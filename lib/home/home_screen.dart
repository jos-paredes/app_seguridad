// ignore_for_file: deprecated_member_use

import 'package:app_seguridad/widgets/custom_alert_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:app_seguridad/auth/models/user_model.dart';
import 'package:app_seguridad/auth/screens/login_screen.dart';
import 'package:app_seguridad/auth/services/auth_service.dart';

import 'widgets/home_header.dart';
import 'widgets/home_drawer.dart';
import 'widgets/guard_card.dart';
import 'widgets/guard_application_sheet.dart';
import 'widgets/guar_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppUser currentUser;

  const HomeScreen({super.key, required this.currentUser});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Servicios
  final AuthService _authService = AuthService();

  // Usuario logueado
  AppUser? _user;
  bool _loadingUser = true;

  // Ordenamiento
  String _currentSort = 'nombre'; // Por defecto ordenar por nombre
  final List<Map<String, dynamic>> _sortOptions = [
    {'value': 'nombre', 'label': 'Nombre (A-Z)', 'icon': Icons.sort_by_alpha},
    {'value': 'vip', 'label': 'VIP primero', 'icon': Icons.star_border},
    {'value': 'ciudad', 'label': 'Ciudad', 'icon': Icons.location_city},
    {'value': 'fecha', 'label': 'Más recientes', 'icon': Icons.new_releases},
  ];

  // ===================== LIFECYCLE =====================
  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  // ===================== LOAD USER =====================
  Future<void> _loadUser() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      setState(() {
        _user = null;
        _loadingUser = false;
      });
      return;
    }

    final query = await FirebaseFirestore.instance
        .collection('users')
        .where('uid', isEqualTo: firebaseUser.uid)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      setState(() {
        _user = null;
        _loadingUser = false;
      });
      return;
    }

    setState(() {
      _user = AppUser.fromMap(query.docs.first.data());
      _loadingUser = false;
    });
    CustomAlertDialog.show(
      context,
      type: AlertType.success,
      title: '¡Inicio de sesión exitoso!',
      message:
          'Bienvenido ${_user?.nombre ?? ""} ${_user?.apellido ?? ""}.\nTu sesión ha sido iniciada correctamente.',
      buttonText: 'Continuar',
    );
  }

  // ===================== ORDENAR GUARDIAS =====================
  List<AppUser> _sortGuards(List<AppUser> guards) {
    switch (_currentSort) {
      case 'nombre':
        guards.sort((a, b) {
          final nameA = (a.nombreCompleto).toLowerCase();
          final nameB = (b.nombreCompleto).toLowerCase();
          return nameA.compareTo(nameB);
        });
        break;

      case 'vip':
        // VIP primero, luego los demás
        guards.sort((a, b) {
          final bool isVipA = a.tieneAuto == true;
          final bool isVipB = b.tieneAuto == true;
          
          if (isVipA && !isVipB) return -1;
          if (!isVipA && isVipB) return 1;
          
          // Si ambos son VIP o no son VIP, ordenar por nombre
          final nameA = (a.nombreCompleto).toLowerCase();
          final nameB = (b.nombreCompleto).toLowerCase();
          return nameA.compareTo(nameB);
        });
        break;

      case 'ciudad':
        guards.sort((a, b) {
          final cityA = (a.ciudad ?? '').toLowerCase();
          final cityB = (b.ciudad ?? '').toLowerCase();
          if (cityA.isEmpty && cityB.isNotEmpty) return 1;
          if (cityB.isEmpty && cityA.isNotEmpty) return -1;
          return cityA.compareTo(cityB);
        });
        break;

      case 'fecha':
        // Ordenar por fecha de creación (asumiendo que hay un campo createdAt)
        // Si no existe, ordenar por nombre
        guards.sort((a, b) {
          return b.createdAt.compareTo(a.createdAt);
        });
        break;
    }
    return guards;
  }

  // ===================== MOSTRAR MENU DE ORDENAMIENTO =====================
  void _showSortMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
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
            mainAxisSize: MainAxisSize.min,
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
              const SizedBox(height: 16),
              
              // Título
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Icon(
                      Icons.sort_rounded,
                      color: Colors.amber.shade600,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Ordenar por',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.amber.shade800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Selecciona cómo quieres ordenar los guardias',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Opciones de ordenamiento
              ..._sortOptions.map((option) {
                final bool isSelected = _currentSort == option['value'];
                return ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.amber.shade100
                          : Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      option['icon'],
                      color: isSelected
                          ? Colors.amber.shade700
                          : Colors.grey.shade600,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    option['label'],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected
                          ? Colors.amber.shade800
                          : Colors.grey.shade800,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: Colors.amber.shade600,
                          size: 22,
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      _currentSort = option['value'];
                    });
                    Navigator.pop(context);
                  },
                );
              }).toList(),

              const SizedBox(height: 20),
              
              // Botón para limpiar filtro
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _currentSort = 'nombre'; // Volver al orden por defecto
                    });
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    side: BorderSide(color: Colors.amber.shade400),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Restablecer orden',
                    style: TextStyle(
                      color: Colors.amber.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  // ===================== UI =====================
  @override
  Widget build(BuildContext context) {
    final String userName = _user != null
        ? '${_user!.nombre} ${_user!.apellido}'
        : 'No hay usuario';

    if (_loadingUser) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.amber.shade600, Colors.amber.shade700],
            ),
          ),
        ),
      ),
      endDrawer: HomeDrawer(
        isUserLoggedIn: _user != null,
        userName: _user != null ? userName : null,
        userEmail: _user?.telefono,
        userPhoto: _user?.photoUrl,
        userRole: _user?.rol,
        guardiaId: _user?.guardiaId,
        onLogout: _handleLogout,
        onLoginTap: _navigateToLogin,
        onPostulateTap: _showGuardApplicationForm,
        currentUser: _user,
      ),
      body: SafeArea(
        child: Column(
          children: [
            HomeHeader(
              onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
              onSortTap: _showSortMenu,
              currentSort: _currentSort,
            ),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('rol', isEqualTo: 'Guardia')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.amber,
                        ),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_search_rounded,
                            size: 80,
                            color: Colors.amber.shade300,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No hay guardias disponibles',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // Obtener guardias y aplicar ordenamiento
                  List<AppUser> guards = snapshot.data!.docs
                      .map(
                        (doc) =>
                            AppUser.fromMap(doc.data() as Map<String, dynamic>),
                      )
                      .toList();

                  // Aplicar ordenamiento
                  guards = _sortGuards(guards);

                  return GridView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.65,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: guards.length,
                    itemBuilder: (context, index) {
                      return GuardCard(
                        guard: guards[index],
                        onTap: () => _showGuardDetail(guards[index]),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===================== ACCIONES =====================
  Future<void> _handleLogout() async {
    await _authService.signOut();
    setState(() => _user = null);
  }

  void _navigateToLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );

    if (FirebaseAuth.instance.currentUser != null) {
      _loadUser();
    }
  }

  void _showGuardApplicationForm() {
    if (_user == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => GuardApplicationSheet(
        user: _user!, // 🔥 PASO CORRECTO
      ),
    );
  }

  void _showGuardDetail(AppUser guard) {
    if (_user == null) {
      // Si no hay usuario logueado, mostrar mensaje
      CustomAlertDialog.show(
        context,
        type: AlertType.warning,
        title: 'Inicia Sesión',
        message: 'Debes iniciar sesión para ver más detalles.',
        buttonText: 'Entendido',
      );
      return;
    }
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, __, ___) => GuardDetailScreen(
          user: guard, // El guardia que se está viendo
          currentUser: _user!, // El usuario que está usando la app
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }
}