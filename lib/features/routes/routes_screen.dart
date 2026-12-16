import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/core/widgets/tosabus_animations.dart';
import 'package:tosabus_mobile/features/bookings/auto_booking_flow.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';
import 'package:tosabus_mobile/features/tracking/bus_map_screen.dart';
import 'package:tosabus_mobile/features/trips/trips_search_screen.dart';

/// Pantalla de rutas con paradas, acceso directo al mapa GPS y reserva de asiento (T-09, RF-05).
class RoutesScreen extends StatefulWidget {
  const RoutesScreen({
    super.key,
    this.routesService,
    this.passengerId = 'pasajero-demo-1',
    this.showAppBar = true,
  });

  final RoutesService? routesService;
  final String passengerId;
  final bool showAppBar;

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  late final RoutesService _service;
  List<dynamic> _rutas = const [];
  final Map<String, List<dynamic>> _paradasPorRuta = {};
  final Map<String, String> _viajePorRuta = {};
  final Map<String, double> _precioPorRuta = {};
  final Set<String> _cargandoParadas = {};
  bool _cargando = true;
  bool _reservando = false;

  @override
  void initState() {
    super.initState();
    _service = widget.routesService ?? RoutesService();
    _cargarRutas();
  }

  Future<void> _cargarRutas() async {
    setState(() => _cargando = true);
    try {
      final lista = await _service.list();
      await _cargarViajesPorRuta();
      if (!mounted) return;
      setState(() {
        _rutas = lista;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _rutas = const [];
        _cargando = false;
      });
    }
  }

  Future<void> _cargarViajesPorRuta() async {
    try {
      final viajes = await _service.api.getList('/trips');
      for (final item in viajes) {
        if (item is! Map) continue;
        final rutaId = (item['rutaId'] ?? item['ruta_id'])?.toString() ?? '';
        final viajeId = item['id']?.toString() ?? '';
        final estado = item['estado']?.toString() ?? '';
        if (rutaId.isEmpty || viajeId.isEmpty) continue;
        if (!_viajePorRuta.containsKey(rutaId) || estado == 'en_curso') {
          _viajePorRuta[rutaId] = viajeId;
          final precio = double.tryParse(item['precio']?.toString() ?? '');
          if (precio != null) {
            _precioPorRuta[rutaId] = precio;
          }
        }
      }
    } catch (_) {
      // En pruebas unitarias o sin viajes cargados usa el respaldo.
    }
  }

  Future<void> _cargarParadas(String rutaId) async {
    if (rutaId.isEmpty ||
        _paradasPorRuta.containsKey(rutaId) ||
        _cargandoParadas.contains(rutaId)) {
      return;
    }

    setState(() => _cargandoParadas.add(rutaId));
    try {
      final paradas = await _service.stops(rutaId);
      if (!mounted) return;
      setState(() {
        _paradasPorRuta[rutaId] = paradas;
        _cargandoParadas.remove(rutaId);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _paradasPorRuta[rutaId] = const [];
        _cargandoParadas.remove(rutaId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return Scaffold(
        backgroundColor: widget.showAppBar ? null : Colors.transparent,
        appBar: widget.showAppBar ? AppBar(title: const Text('Rutas')) : null,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_rutas.isEmpty) {
      return Scaffold(
        backgroundColor: widget.showAppBar ? null : Colors.transparent,
        appBar: widget.showAppBar ? AppBar(title: const Text('Rutas')) : null,
        body: const Center(child: Text('No hay rutas disponibles')),
      );
    }
    return Scaffold(
      backgroundColor: widget.showAppBar ? null : Colors.transparent,
      appBar: widget.showAppBar ? AppBar(title: const Text('Rutas')) : null,
      body: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          16,
          widget.showAppBar ? 16 : 68,
          16,
          16,
        ),
        itemCount: _rutas.length,
        itemBuilder: (context, index) {
          final ruta = Map<String, dynamic>.from(_rutas[index] as Map);
          final id = (ruta['id'] as String?) ?? '';
          final nombre = (ruta['nombre'] as String?) ?? 'Ruta ${index + 1}';
          final origen = (ruta['origen'] as String?) ?? '';
          final destino = (ruta['destino'] as String?) ?? '';
          final paradas = _paradasPorRuta[id];
          final cargandoParadas = _cargandoParadas.contains(id);

          return TosabusFadeSlideIn(
            delayMs: index * 45,
            child: Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              leading: const TosabusSquircleIcon(icon: Icons.directions_bus),
              title: Text(
                nombre,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: TosabusColors.carbonVerdoso,
                ),
              ),
              subtitle: Text(
                'De $origen a $destino',
                style: const TextStyle(color: TosabusColors.grisMusgo),
              ),
              onExpansionChanged: (expandido) {
                if (expandido) {
                  _cargarParadas(id);
                }
              },
              children: [
                if (cargandoParadas)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (paradas == null || paradas.isEmpty)
                  const ListTile(
                    title: Text(
                      'No hay paradas registradas para esta ruta',
                      style: TextStyle(color: TosabusColors.grisMusgo),
                    ),
                  )
                else
                  ...paradas.map((item) {
                    final p = Map<String, dynamic>.from(item as Map);
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: TosabusColors.azulCielo,
                        size: 20,
                      ),
                      title: Text((p['nombre'] as String?) ?? 'Parada'),
                      subtitle: Text('Orden: ${p['orden'] ?? ''}'),
                    );
                  }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: id.isEmpty
                              ? null
                              : () {
                                  final viajeId = _viajePorRuta[id] ??
                                      '66666666-6666-4666-8666-666666666002';
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => BusMapScreen(
                                        tripId: viajeId,
                                        routeId: id,
                                      ),
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.gps_fixed, size: 17),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Ver mapa (GPS)', maxLines: 1),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: (id.isEmpty || _reservando)
                              ? null
                              : () async {
                                  final viajeId = _viajePorRuta[id];
                                  if (viajeId == null) {
                                    await Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => TripsSearchScreen(
                                          passengerId: widget.passengerId,
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  setState(() => _reservando = true);
                                  await reservarYRedirigirAPago(
                                    context: context,
                                    journeyId: viajeId,
                                    passengerId: widget.passengerId,
                                    amount: _precioPorRuta[id] ?? 1.25,
                                    routeId: id,
                                    routeName: nombre,
                                  );
                                  if (mounted) {
                                    setState(() => _reservando = false);
                                  }
                                },
                          icon: const Icon(Icons.event_seat, size: 17),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Reservar asiento', maxLines: 1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          );
        },
      ),
    );
  }
}
