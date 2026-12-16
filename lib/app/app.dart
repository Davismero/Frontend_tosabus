import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../core/api/api_service.dart';
import '../core/theme/tosabus_colors.dart';
import '../core/theme/tosabus_theme.dart';
import '../core/widgets/tosabus_animations.dart';
import '../core/widgets/tosabus_bottom_nav.dart';
import '../features/auth/auth_service.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/bookings/ticket_history_screen.dart';
import '../features/bookings/validate_qr_screen.dart';
import '../features/fares/fares_screen.dart';
import '../features/legal/privacy_policy_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/routes/routes_screen.dart';
import '../features/schedules/schedules_screen.dart';
import '../features/trips/driver_routes_screen.dart';
import '../features/trips/driver_trip_screen.dart';
import '../features/trips/my_trips_screen.dart';

/// Raíz de la aplicación TosaBus (T-02, T-09, T-14, T-15).
class TosabusApp extends StatefulWidget {
  const TosabusApp({
    super.key,
    this.requireAuth = true,
    this.authService,
    this.showSplash = false,
  });

  final bool requireAuth;
  final AuthService? authService;
  final bool showSplash;

  @override
  State<TosabusApp> createState() => _TosabusAppState();
}

class _TosabusAppState extends State<TosabusApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AuthService _authService;
  MobileSession? _session;
  late bool _mostrandoSplash;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _mostrandoSplash = widget.showSplash;
  }

  Future<void> _cerrarSesion() async {
    final actual = _session;
    ApiService.defaultBearerToken = null;
    if (mounted) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      setState(() => _session = null);
    }
    if (actual != null) {
      try {
        await _authService
            .logout(actual.refreshToken)
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        // La sesión local ya quedó cerrada incluso si el backend no responde.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'TosaBus',
      debugShowCheckedModeBanner: false,
      theme: tosabusTheme(),
      builder: (context, child) {
        if (!kIsWeb || MediaQuery.sizeOf(context).width <= 520 || child == null) {
          return child ?? const SizedBox.shrink();
        }
        return _MarcoTelefonoWeb(child: child);
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _mostrandoSplash
            ? SplashScreen(
                key: const ValueKey('splash'),
                onFinished: () {
                  if (mounted) setState(() => _mostrandoSplash = false);
                },
              )
            : (widget.requireAuth && _session == null)
                ? LoginScreen(
                    key: const ValueKey('login'),
                    authService: _authService,
                    onAuthenticated: (sesion) =>
                        setState(() => _session = sesion),
                  )
                : TosabusHome(
                    key: const ValueKey('home'),
                    session: _session,
                    onLogout: widget.requireAuth ? _cerrarSesion : null,
                  ),
      ),
    );
  }
}

/// Simula un iPhone 17 Pro (402x874) en escritorio Web y ajusta el MediaQuery de cada pantalla.
class _MarcoTelefonoWeb extends StatelessWidget {
  const _MarcoTelefonoWeb({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mediaActual = MediaQuery.of(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF6F8F7),
            Color(0xFFE9EFEA),
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              width: 422,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1A221C),
                borderRadius: BorderRadius.circular(44),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 28,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 8),
                    child: Container(
                      width: 96,
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E1310),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xFF2E3831),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 402,
                    height: 874,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: MediaQuery(
                        data: mediaActual.copyWith(
                          size: const Size(402, 874),
                        ),
                        child: child,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 120,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4C594F),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PestanaConfig {
  const _PestanaConfig({required this.item, required this.pantalla});

  final BottomNavigationBarItem item;
  final Widget pantalla;
}

/// Página principal con pestañas dinámicas según el rol autenticado (pasajero o conductor).
///
/// Anotación para exposición:
/// - Si [session] es de un conductor (`isDriver`), muestra el flujo operativo:
///   1. Mi viaje (`DriverTripScreen`, T-22/T-23): inicia/finaliza el viaje y comparte GPS con consentimiento (RF-28).
///   2. Validar QR (`ValidateQrScreen`, T-20): escanea o valida el boleto digital del pasajero al abordar.
///   3. Mapa (`BusMapScreen`, T-25/T-26): muestra ruta, paradas y ubicación en vivo.
///   4. Rutas (`RoutesScreen`, T-09): consulta rutas y paradas de la cooperativa.
/// - Si [session] es de un pasajero (`isPassenger`), muestra el flujo de compra y viaje:
///   1. Rutas, 2. Horarios, 3. Tarifas (T-09): catálogo real desde PostgreSQL/Supabase.
///   4. Viajes (`TripsSearchScreen`, T-14): búsqueda por origen, destino y fecha.
///   5. Reservar (`BookingScreen`, T-15): selección de asiento con bloqueo anti-duplicados (RF-11).
///   6. Boletos (`TicketHistoryScreen`, T-17/T-19): historial y código QR del pasajero.
///   7. Mapa (`BusMapScreen`, T-25/T-26): seguimiento en tiempo real por WebSocket.
class TosabusHome extends StatefulWidget {
  const TosabusHome({
    super.key,
    this.session,
    this.onLogout,
  });

  final MobileSession? session;
  final VoidCallback? onLogout;

  @override
  State<TosabusHome> createState() => _TosabusHomeState();
}

class _TosabusHomeState extends State<TosabusHome> {
  int _tabIndex = 0;
  String _viajeProgramadoId = '66666666-6666-4666-8666-666666666001';
  String _rutaEnCursoId = '33333333-3333-4333-8333-333333333331';

  String? _conductorTripId;
  String? _conductorReturnTripId;
  String? _conductorRouteId;
  String? _conductorOrigen;
  String? _conductorDestino;
  String _conductorStatus = 'programado';
  bool _conductorEsRegreso = false;

  @override
  void initState() {
    super.initState();
    _cargarViajesActivos();
  }

  @override
  void didUpdateWidget(covariant TosabusHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session?.accessToken != widget.session?.accessToken) {
      _cargarViajesActivos();
    }
  }

  /// Carga los IDs reales de viajes programados y en curso desde `/api/v1/trips`
  /// cuando existe sesión autenticada; conserva los IDs demo de respaldo si falla.
  Future<void> _cargarViajesActivos() async {
    if (widget.session == null) return;
    try {
      final viajes = await ApiService().getList('/trips');
      if (!mounted || viajes.isEmpty) return;

      String? programado;
      String? enCurso;
      String? rutaEnCurso;

      for (final item in viajes) {
        if (item is! Map) continue;
        final id = item['id']?.toString();
        final estado = item['estado']?.toString();
        final ruta = (item['rutaId'] ?? item['ruta_id'])?.toString();
        if (id == null || id.isEmpty) continue;

        if (programado == null && estado == 'programado') {
          programado = id;
        }
        if (enCurso == null && estado == 'en_curso') {
          enCurso = id;
          if (ruta != null && ruta.isNotEmpty) rutaEnCurso = ruta;
        }
      }

      final primero = viajes.first is Map ? viajes.first as Map : null;
      final primerId = primero?['id']?.toString();
      final primeraRuta =
          (primero?['rutaId'] ?? primero?['ruta_id'])?.toString();

      setState(() {
        _viajeProgramadoId = programado ?? primerId ?? _viajeProgramadoId;
        _rutaEnCursoId = rutaEnCurso ?? primeraRuta ?? _rutaEnCursoId;
      });
    } catch (_) {
      // Mantiene los IDs demo de respaldo en modo offline o pruebas locales.
    }
  }

  List<_PestanaConfig> _construirPestanas() {
    final esConductor = widget.session?.isDriver ?? false;
    final esPasajero = widget.session?.isPassenger ?? false;
    final pasajeroId = widget.session?.userId ?? 'pasajero-demo-1';
    final conductorId = widget.session?.userId ?? 'conductor-demo-1';

    if (esConductor) {
      final tripIdActivo = _conductorTripId ?? _viajeProgramadoId;
      final returnTripIdActivo =
          _conductorReturnTripId ?? '66666666-6666-4666-8666-666666666101';
      final routeIdActivo = _conductorRouteId ?? _rutaEnCursoId;

      return [
        _PestanaConfig(
          item: const BottomNavigationBarItem(
            icon: Icon(Icons.play_circle_outline),
            label: 'Mi viaje',
          ),
          pantalla: DriverTripScreen(
            tripId: tripIdActivo,
            returnTripId: returnTripIdActivo,
            routeId: routeIdActivo,
            origen: _conductorOrigen,
            destino: _conductorDestino,
            initialIsReturn: _conductorEsRegreso,
            initialStatus: _conductorStatus,
            driverId: conductorId,
            showAppBar: false,
          ),
        ),
        _PestanaConfig(
          item: const BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Validar QR',
          ),
          pantalla: ValidateQrScreen(
            driverId: conductorId,
            initialJourneyId: tripIdActivo,
            showAppBar: false,
          ),
        ),
        _PestanaConfig(
          item: const BottomNavigationBarItem(
            icon: Icon(Icons.route),
            label: 'Rutas',
          ),
          pantalla: DriverRoutesScreen(
            driverId: conductorId,
            showAppBar: false,
            onSelectTrip: ({
              required tripId,
              returnTripId,
              required routeId,
              required origen,
              required destino,
              required initialStatus,
              required isReturn,
            }) {
              setState(() {
                _conductorTripId = tripId;
                _conductorReturnTripId = returnTripId;
                _conductorRouteId = routeId;
                _conductorOrigen = origen;
                _conductorDestino = destino;
                _conductorStatus = initialStatus;
                _conductorEsRegreso = isReturn;
                _tabIndex = 0;
              });
            },
          ),
        ),
      ];
    }

    return <_PestanaConfig>[
      _PestanaConfig(
        item: const BottomNavigationBarItem(icon: Icon(Icons.route), label: 'Rutas'),
        pantalla: RoutesScreen(passengerId: pasajeroId, showAppBar: false),
      ),
      const _PestanaConfig(
        item: BottomNavigationBarItem(
          icon: Icon(Icons.access_time),
          label: 'Horarios',
        ),
        pantalla: SchedulesScreen(showAppBar: false),
      ),
      const _PestanaConfig(
        item: BottomNavigationBarItem(
          icon: Icon(Icons.payments),
          label: 'Tarifas',
        ),
        pantalla: FaresScreen(showAppBar: false),
      ),
      _PestanaConfig(
        item: const BottomNavigationBarItem(
          icon: Icon(Icons.directions_bus),
          label: 'Mis viajes',
        ),
        pantalla: MyTripsScreen(passengerId: pasajeroId, showAppBar: false),
      ),
      _PestanaConfig(
        item: const BottomNavigationBarItem(
          icon: Icon(Icons.receipt_long),
          label: 'Boletos',
        ),
        pantalla: TicketHistoryScreen(passengerId: pasajeroId, showAppBar: false),
      ),
      if (!esPasajero) ...[
        _PestanaConfig(
          item: const BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Validar QR',
          ),
          pantalla: ValidateQrScreen(
            driverId: conductorId,
            initialJourneyId: _viajeProgramadoId,
            showAppBar: false,
          ),
        ),
        _PestanaConfig(
          item: const BottomNavigationBarItem(
            icon: Icon(Icons.play_circle_outline),
            label: 'Mi viaje',
          ),
          pantalla: DriverTripScreen(
            driverId: conductorId,
            tripId: _viajeProgramadoId,
            showAppBar: false,
          ),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final pestanas = _construirPestanas();
    final indiceSeguro = _tabIndex < pestanas.length ? _tabIndex : 0;

    return Scaffold(
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                color: TosabusColors.blanco,
                border: Border(
                  bottom: BorderSide(
                    color: TosabusColors.verdeTosaBus,
                    width: 3,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/logo_tosabus.png',
                    height: 68,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.session == null
                        ? 'Menú principal'
                        : widget.session!.isDriver
                            ? 'Cuenta Conductor'
                            : 'Cuenta Pasajero',
                    style: const TextStyle(
                      color: TosabusColors.grisMusgo,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.person_outline,
                color: TosabusColors.verdeTosaBus,
              ),
              title: const Text('Perfil'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProfileScreen(
                      fallbackEmail: widget.session?.email ?? '',
                      fallbackRole: widget.session?.role ?? 'pasajero',
                      onLogout: widget.onLogout,
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.privacy_tip_outlined,
                color: TosabusColors.grisMusgo,
              ),
              title: const Text('Política de Privacidad'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyPolicyScreen(),
                  ),
                );
              },
            ),
            if (widget.onLogout != null)
              ListTile(
                leading: const Icon(
                  Icons.logout,
                  color: TosabusColors.rojo,
                ),
                title: const Text(
                  'Cerrar sesión',
                  style: TextStyle(color: TosabusColors.rojo),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onLogout!();
                },
              ),
          ],
        ),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              TosabusColors.blanco,
              TosabusColors.cremaVerdoso,
            ],
          ),
        ),
        child: Stack(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: KeyedSubtree(
                key: ValueKey<int>(indiceSeguro),
                child: pestanas[indiceSeguro].pantalla,
              ),
            ),
            if (pestanas[indiceSeguro].item.label != 'Horarios' &&
                !((widget.session?.isDriver ?? false) &&
                    pestanas[indiceSeguro].item.label == 'Rutas'))
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 76,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.55, 1.0],
                        colors: [
                          TosabusColors.blanco,
                          TosabusColors.blanco.withValues(alpha: 0.88),
                          TosabusColors.blanco.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 12,
              left: 16,
              child: SafeArea(
                bottom: false,
                child: Builder(
                  builder: (ctx) => TosabusScaleTap(
                    onTap: () => Scaffold.of(ctx).openDrawer(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: TosabusColors.blanco,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: TosabusColors.verdeTosaBus,
                          width: 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.menu,
                        size: 21,
                        color: TosabusColors.verdeTosaBus,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: TosabusAnimatedBottomNav(
        currentIndex: indiceSeguro,
        onTap: (i) => setState(() => _tabIndex = i),
        items: pestanas.map((p) {
          final iconWidget = p.item.icon;
          final iconData =
              iconWidget is Icon ? (iconWidget.icon ?? Icons.circle) : Icons.circle;
          return TosabusNavItem(
            icon: iconData,
            label: p.item.label ?? '',
          );
        }).toList(),
      ),
    );
  }
}
