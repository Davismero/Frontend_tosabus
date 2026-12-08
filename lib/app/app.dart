import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../core/api/api_service.dart';
import '../core/theme/tosabus_colors.dart';
import '../core/theme/tosabus_theme.dart';
import '../features/auth/auth_service.dart';
import '../features/auth/login_screen.dart';
import '../features/bookings/ticket_history_screen.dart';
import '../features/bookings/validate_qr_screen.dart';
import '../features/fares/fares_screen.dart';
import '../features/legal/privacy_policy_screen.dart';
import '../features/routes/routes_screen.dart';
import '../features/schedules/schedules_screen.dart';
import '../features/trips/driver_routes_screen.dart';
import '../features/trips/driver_trip_screen.dart';
import '../features/trips/trips_search_screen.dart';

/// Raíz de la aplicación TosaBus (T-02, T-09, T-14, T-15).
class TosabusApp extends StatefulWidget {
  const TosabusApp({
    super.key,
    this.requireAuth = true,
    this.authService,
  });

  final bool requireAuth;
  final AuthService? authService;

  @override
  State<TosabusApp> createState() => _TosabusAppState();
}

class _TosabusAppState extends State<TosabusApp> {
  late final AuthService _authService;
  MobileSession? _session;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
  }

  Future<void> _cerrarSesion() async {
    final actual = _session;
    try {
      if (actual != null) {
        await _authService.logout(actual.refreshToken);
      }
    } finally {
      ApiService.defaultBearerToken = null;
      if (mounted) {
        setState(() => _session = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TosaBus',
      debugShowCheckedModeBanner: false,
      theme: tosabusTheme(),
      builder: (context, child) {
        if (!kIsWeb || MediaQuery.sizeOf(context).width <= 520 || child == null) {
          return child ?? const SizedBox.shrink();
        }
        return _MarcoTelefonoWeb(child: child);
      },
      home: (widget.requireAuth && _session == null)
          ? LoginScreen(
              authService: _authService,
              onAuthenticated: (sesion) => setState(() => _session = sesion),
            )
          : TosabusHome(
              session: _session,
              onLogout: widget.requireAuth ? _cerrarSesion : null,
            ),
    );
  }
}

/// Simula la carcasa de un teléfono móvil alargado en escritorio Web para demostraciones.
class _MarcoTelefonoWeb extends StatelessWidget {
  const _MarcoTelefonoWeb({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final altoPantalla = MediaQuery.sizeOf(context).height;
    final altoMarco = (altoPantalla - 16).clamp(680.0, 900.0);

    return ColoredBox(
      color: const Color(0xFFE4ECE2),
      child: Center(
        child: Container(
          width: 372,
          height: altoMarco,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF1A221C),
            borderRadius: BorderRadius.circular(38),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Container(
                  width: 90,
                  height: 6,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3A463D),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: child,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 2),
                child: Container(
                  width: 110,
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
          ),
        ),
        _PestanaConfig(
          item: const BottomNavigationBarItem(
            icon: Icon(Icons.route),
            label: 'Rutas',
          ),
          pantalla: DriverRoutesScreen(
            driverId: conductorId,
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
        pantalla: RoutesScreen(passengerId: pasajeroId),
      ),
      const _PestanaConfig(
        item: BottomNavigationBarItem(
          icon: Icon(Icons.access_time),
          label: 'Horarios',
        ),
        pantalla: SchedulesScreen(),
      ),
      const _PestanaConfig(
        item: BottomNavigationBarItem(
          icon: Icon(Icons.payments),
          label: 'Tarifas',
        ),
        pantalla: FaresScreen(),
      ),
      _PestanaConfig(
        item: const BottomNavigationBarItem(
          icon: Icon(Icons.directions_bus),
          label: 'Viajes',
        ),
        pantalla: TripsSearchScreen(passengerId: pasajeroId),
      ),
      _PestanaConfig(
        item: const BottomNavigationBarItem(
          icon: Icon(Icons.receipt_long),
          label: 'Boletos',
        ),
        pantalla: TicketHistoryScreen(passengerId: pasajeroId),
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
          ),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final pestanas = _construirPestanas();
    final indiceSeguro = _tabIndex < pestanas.length ? _tabIndex : 0;
    final rolTexto = widget.session == null
        ? ''
        : widget.session!.isDriver
            ? ' · Conductor'
            : ' · Pasajero';

    return Scaffold(
      appBar: AppBar(
        title: Text('TosaBus$rolTexto'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.privacy_tip_outlined),
            tooltip: 'Política de Privacidad',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PrivacyPolicyScreen(),
                ),
              );
            },
          ),
          if (widget.onLogout != null)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Cerrar sesión',
              onPressed: widget.onLogout,
            ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                color: TosabusColors.verdeTosaBus,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(
                    Icons.directions_bus,
                    color: TosabusColors.dorado,
                    size: 36,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'TosaBus',
                    style: TextStyle(
                      color: TosabusColors.blanco,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    widget.session == null
                        ? 'Menú principal'
                        : widget.session!.isDriver
                            ? 'Conductor'
                            : 'Pasajero',
                    style: const TextStyle(
                      color: TosabusColors.cremaVerdoso,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < pestanas.length; i++)
              ListTile(
                leading: DefaultTextStyle.merge(
                  style: TextStyle(
                    color: i == indiceSeguro
                        ? TosabusColors.verdeTosaBus
                        : TosabusColors.carbonVerdoso,
                  ),
                  child: IconTheme(
                    data: IconThemeData(
                      color: i == indiceSeguro
                          ? TosabusColors.verdeTosaBus
                          : TosabusColors.carbonVerdoso,
                    ),
                    child: pestanas[i].item.icon,
                  ),
                ),
                title: Text(
                  pestanas[i].item.label ?? '',
                  style: TextStyle(
                    fontWeight:
                        i == indiceSeguro ? FontWeight.bold : FontWeight.normal,
                    color: i == indiceSeguro
                        ? TosabusColors.verdeTosaBus
                        : TosabusColors.carbonVerdoso,
                  ),
                ),
                selected: i == indiceSeguro,
                onTap: () {
                  setState(() => _tabIndex = i);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
      body: pestanas[indiceSeguro].pantalla,
    );
  }
}
