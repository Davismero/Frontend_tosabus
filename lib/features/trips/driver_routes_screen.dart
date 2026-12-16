import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/core/widgets/tosabus_animations.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';
import 'package:tosabus_mobile/features/trips/driver_trip_screen.dart';

/// Pantalla exclusiva del conductor para elegir su ruta (ida o regreso) y empezar viaje.
///
/// Está separada de `RoutesScreen` (pasajeros) para no mezclar reservas de asientos
/// con la operación del bus.
class DriverRoutesScreen extends StatefulWidget {
  const DriverRoutesScreen({
    super.key,
    required this.driverId,
    this.routesService,
    this.onSelectTrip,
    this.showAppBar = true,
  });

  final String driverId;
  final RoutesService? routesService;
  final void Function({
    required String tripId,
    String? returnTripId,
    required String routeId,
    required String origen,
    required String destino,
    required String initialStatus,
    required bool isReturn,
  })? onSelectTrip;
  final bool showAppBar;

  @override
  State<DriverRoutesScreen> createState() => _DriverRoutesScreenState();
}

class _DriverRoutesScreenState extends State<DriverRoutesScreen> {
  late final RoutesService _routesService;
  List<Map<String, dynamic>> _rutas = const [];
  final Map<String, Map<String, dynamic>> _viajePorRuta = {};
  final Map<String, Map<String, dynamic>> _viajeRegresoPorRuta = {};
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _routesService = widget.routesService ?? RoutesService();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final rutasRaw = await _routesService.list();
      final rutas = rutasRaw
          .whereType<Map>()
          .map((r) => Map<String, dynamic>.from(r))
          .toList();

      try {
        final viajesRaw = await _routesService.api.getList('/trips');
        _viajePorRuta.clear();
        _viajeRegresoPorRuta.clear();
        final viajesPorRutaLista = <String, List<Map<String, dynamic>>>{};
        for (final item in viajesRaw) {
          if (item is! Map) continue;
          final v = Map<String, dynamic>.from(item);
          final rutaId = (v['rutaId'] ?? v['ruta_id'])?.toString() ?? '';
          if (rutaId.isEmpty) continue;
          viajesPorRutaLista.putIfAbsent(rutaId, () => []).add(v);
        }

        for (final entry in viajesPorRutaLista.entries) {
          final rutaId = entry.key;
          final lista = entry.value;
          final enCurso = lista
              .where((v) => v['estado'] == 'en_curso')
              .toList();
          final programados = lista
              .where((v) => v['estado'] == 'programado')
              .toList();

          final ida = enCurso.isNotEmpty
              ? enCurso.first
              : (programados.isNotEmpty ? programados.first : lista.first);
          _viajePorRuta[rutaId] = ida;

          // Para el regreso, prioriza un viaje programado distinto al de ida.
          final regresoDistinto = programados
              .where((v) => v['id'] != ida['id'])
              .toList();
          if (regresoDistinto.isNotEmpty) {
            _viajeRegresoPorRuta[rutaId] = regresoDistinto.first;
          } else if (programados.isNotEmpty) {
            _viajeRegresoPorRuta[rutaId] = programados.first;
          }
        }
      } catch (_) {
        // Mantiene respaldo si aún no hay viajes cargados.
      }

      if (!mounted) return;
      setState(() {
        _rutas = rutas;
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

  Future<void> _abrirControlViaje({
    required String tripId,
    String? returnTripId,
    required String routeId,
    required String origen,
    required String destino,
    required String initialStatus,
    required String routeName,
    required bool isReturn,
  }) async {
    if (widget.onSelectTrip != null) {
      widget.onSelectTrip!(
        tripId: tripId,
        returnTripId: returnTripId,
        routeId: routeId,
        origen: origen,
        destino: destino,
        initialStatus: initialStatus,
        isReturn: isReturn,
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DriverTripScreen(
          tripId: tripId,
          returnTripId: returnTripId,
          routeId: routeId,
          origen: origen,
          destino: destino,
          initialIsReturn: isReturn,
          driverId: widget.driverId,
          initialStatus: initialStatus,
          routeName: routeName,
        ),
      ),
    );
    await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final contenido = _cargando
        ? const Center(child: CircularProgressIndicator())
        : _rutas.isEmpty
            ? const Center(child: Text('No hay rutas asignadas'))
            : ListView.builder(
                padding: EdgeInsets.fromLTRB(16, widget.showAppBar ? 16 : 68, 16, 16),
                itemCount: _rutas.length,
                itemBuilder: (context, index) {
                  final ruta = _rutas[index];
                  final id = (ruta['id'] ?? '').toString();
                  final nombre = (ruta['nombre'] ?? 'Ruta').toString();
                  final origen = (ruta['origen'] ?? '').toString();
                  final destino = (ruta['destino'] ?? '').toString();
                  final viaje = _viajePorRuta[id];
                  final viajeId = (viaje?['id'] ??
                          '66666666-6666-4666-8666-666666666001')
                      .toString();
                  final estado =
                      (viaje?['estado'] ?? 'programado').toString();
                  final viajeRegreso = _viajeRegresoPorRuta[id];
                  final viajeRegresoId =
                      (viajeRegreso?['id'] ?? viajeId).toString();
                  final estadoRegreso =
                      (viajeRegreso?['estado'] ?? 'programado').toString();
                  final terminado = estado == 'completado';
                  final enCurso = estado == 'en_curso';

                  return TosabusFadeSlideIn(
                    delayMs: index * 45,
                    child: Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const TosabusSquircleIcon(
                                  icon: Icons.directions_bus,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    nombre,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: TosabusColors.carbonVerdoso,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Ida: $origen → $destino\nRegreso: $destino → $origen',
                              style: const TextStyle(
                                color: TosabusColors.grisMusgo,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _abrirControlViaje(
                                      tripId: viajeId,
                                      returnTripId: viajeRegresoId != viajeId
                                          ? viajeRegresoId
                                          : null,
                                      routeId: id,
                                      origen: origen,
                                      destino: destino,
                                      initialStatus: estado,
                                      routeName: '$origen → $destino',
                                      isReturn: false,
                                    ),
                                    icon: Icon(
                                      enCurso
                                          ? Icons.gps_fixed
                                          : Icons.play_arrow,
                                    ),
                                    label: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        enCurso
                                            ? 'Viaje en curso'
                                            : terminado
                                                ? 'Viaje completado'
                                                : 'Empezar viaje',
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _abrirControlViaje(
                                      tripId: viajeId,
                                      returnTripId: viajeRegresoId != viajeId
                                          ? viajeRegresoId
                                          : null,
                                      routeId: id,
                                      origen: origen,
                                      destino: destino,
                                      initialStatus: estadoRegreso,
                                      routeName: '$destino → $origen (Regreso)',
                                      isReturn: true,
                                    ),
                                    icon: const Icon(Icons.swap_horiz),
                                    label: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        terminado
                                            ? 'Empezar regreso'
                                            : 'Preparar regreso',
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );

    return Scaffold(
      backgroundColor: widget.showAppBar ? null : Colors.transparent,
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text('Mis rutas (Conductor)'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Actualizar rutas',
                  onPressed: _cargando ? null : _cargar,
                ),
              ],
            )
          : null,
      body: widget.showAppBar
          ? contenido
          : Stack(
              children: [
                contenido,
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
                  right: 16,
                  child: SafeArea(
                    bottom: false,
                    child: Tooltip(
                      message: 'Actualizar rutas',
                      child: TosabusScaleTap(
                        onTap: _cargando ? () {} : _cargar,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: TosabusColors.blanco,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: TosabusColors.verdeTosaBus,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: TosabusColors.carbonVerdoso
                                    .withValues(alpha: 0.10),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: _cargando
                              ? const Padding(
                                  padding: EdgeInsets.all(11),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: TosabusColors.verdeTosaBus,
                                  ),
                                )
                              : const Icon(
                                  Icons.refresh,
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
    );
  }
}
