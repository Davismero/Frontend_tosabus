import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/tracking/bus_map_screen.dart';
import 'package:tosabus_mobile/features/tracking/tracking_service.dart';
import 'package:tosabus_mobile/features/trips/trips_service.dart';

/// Pantalla de control de viaje del conductor (T-22, T-23, RF-23, RF-24).
/// Al iniciar, el viaje pasa a `en_curso`; el envío de ubicación requiere
/// consentimiento explícito del conductor y se detiene al finalizar el viaje.
class DriverTripScreen extends StatefulWidget {
  const DriverTripScreen({
    super.key,
    required this.tripId,
    this.returnTripId,
    this.routeId,
    this.origen,
    this.destino,
    this.initialIsReturn = false,
    this.driverId = 'conductor-demo-1',
    this.initialStatus = 'programado',
    this.routeName,
    this.tripsService,
    this.trackingService,
    this.showAppBar = true,
  });

  final String tripId;
  final String? returnTripId;
  final String? routeId;
  final String? origen;
  final String? destino;
  final bool initialIsReturn;
  final String driverId;
  final String initialStatus;
  final String? routeName;
  final TripsService? tripsService;
  final TrackingService? trackingService;
  final bool showAppBar;

  @override
  State<DriverTripScreen> createState() => _DriverTripScreenState();
}

class _DriverTripScreenState extends State<DriverTripScreen> {
  late final TripsService _service;
  late final TrackingService _trackingService;
  late String _idaTripId;
  String? _regresoTripId;
  late String _routeId;
  String _origen = 'Tosagua';
  String _destino = 'Destino';
  bool _esRegreso = false;
  late String _estadoIda;
  String _estadoRegreso = 'programado';
  bool _cargando = false;
  bool _consentimientoUbicacion = false;
  bool _enviandoUbicacion = false;
  String? _ultimoEnvio;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.tripsService ?? TripsService();
    _trackingService = widget.trackingService ?? TrackingService();
    _idaTripId = widget.tripId;
    _regresoTripId = widget.returnTripId;
    _routeId = widget.routeId ?? '22222222-2222-4222-8222-222222222001';
    if (widget.origen != null && widget.origen!.isNotEmpty) {
      _origen = widget.origen!;
    }
    if (widget.destino != null && widget.destino!.isNotEmpty) {
      _destino = widget.destino!;
    }
    _esRegreso = widget.initialIsReturn;
    _estadoIda = widget.initialStatus;
    if (widget.tripsService == null) {
      _cargarContextoViaje();
    }
  }

  @override
  void didUpdateWidget(covariant DriverTripScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripId != widget.tripId ||
        oldWidget.returnTripId != widget.returnTripId ||
        oldWidget.routeId != widget.routeId ||
        oldWidget.initialIsReturn != widget.initialIsReturn) {
      setState(() {
        _idaTripId = widget.tripId;
        _regresoTripId = widget.returnTripId;
        if (widget.routeId != null) _routeId = widget.routeId!;
        if (widget.origen != null && widget.origen!.isNotEmpty) {
          _origen = widget.origen!;
        }
        if (widget.destino != null && widget.destino!.isNotEmpty) {
          _destino = widget.destino!;
        }
        _esRegreso = widget.initialIsReturn;
        if (oldWidget.tripId != widget.tripId) {
          _estadoIda = widget.initialStatus;
        }
        _error = null;
      });
      if (widget.tripsService == null) {
        _cargarContextoViaje();
      }
    }
  }

  String get _tripIdActual =>
      (_esRegreso && _regresoTripId != null) ? _regresoTripId! : _idaTripId;

  String get _estado => _esRegreso ? _estadoRegreso : _estadoIda;

  set _estado(String valor) {
    if (_esRegreso) {
      _estadoRegreso = valor;
    } else {
      _estadoIda = valor;
    }
  }

  String get _etiquetaRecorridoActual =>
      _esRegreso ? '$_destino → $_origen (Regreso)' : '$_origen → $_destino (Ida)';

  Future<void> _cargarContextoViaje() async {
    try {
      final viajes = await _service.api.getList('/trips');
      Map<String, dynamic>? actual;
      for (final item in viajes) {
        if (item is Map && item['id']?.toString() == _idaTripId) {
          actual = Map<String, dynamic>.from(item);
          break;
        }
      }
      if (actual == null) return;

      final rutaId =
          (actual['rutaId'] ?? actual['ruta_id'])?.toString() ?? _routeId;
      final estadoActual = actual['estado']?.toString() ?? _estadoIda;

      String? regresoId;
      String? estadoRegreso;
      for (final item in viajes) {
        if (item is! Map) continue;
        final vRuta = (item['rutaId'] ?? item['ruta_id'])?.toString();
        final vId = item['id']?.toString();
        if (vRuta == rutaId && vId != null && vId != _idaTripId) {
          regresoId = vId;
          estadoRegreso = item['estado']?.toString() ?? 'programado';
          break;
        }
      }

      String orig = _origen;
      String dest = _destino;
      final rutas = await _service.api.getList('/routes');
      for (final r in rutas) {
        if (r is Map && r['id']?.toString() == rutaId) {
          orig = r['origen']?.toString() ?? orig;
          dest = r['destino']?.toString() ?? dest;
          break;
        }
      }

      if (!mounted) return;
      setState(() {
        _routeId = rutaId;
        _estadoIda = estadoActual;
        if (regresoId != null) {
          _regresoTripId ??= regresoId;
          _estadoRegreso = estadoRegreso ?? _estadoRegreso;
        }
        _origen = orig;
        _destino = dest;
      });
    } catch (_) {
      // Mantiene valores iniciales en pruebas sin red.
    }
  }

  bool get _gpsActivo => _estado == 'en_curso' && _consentimientoUbicacion;

  Future<void> _iniciarViaje() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final res = await _service.startTrip(_tripIdActual);
      if (!mounted) return;
      setState(() {
        _estado = (res['estado'] as String?) ?? 'en_curso';
        _cargando = false;
      });
    } catch (_) {
      await _cargarContextoViaje();
      if (!mounted) return;
      setState(() {
        _cargando = false;
        if (_estado == 'programado') {
          _error = 'No se pudo iniciar el viaje.';
        }
      });
    }
  }

  Future<void> _finalizarViaje() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final res = await _service.finishTrip(_tripIdActual);
      if (!mounted) return;
      setState(() {
        _estado = (res['estado'] as String?) ?? 'completado';
        _cargando = false;
      });
    } catch (_) {
      await _cargarContextoViaje();
      if (!mounted) return;
      setState(() {
        _cargando = false;
        if (_estado == 'en_curso') {
          _error = 'No se pudo finalizar el viaje.';
        }
      });
    }
  }

  Future<void> _reiniciarViaje() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final res = await _service.restartTrip(_tripIdActual);
      if (!mounted) return;
      setState(() {
        _estado = (res['estado'] as String?) ?? 'programado';
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = 'No se pudo reiniciar el viaje.';
      });
    }
  }

  Future<void> _enviarUbicacion() async {
    if (!_gpsActivo) return;
    setState(() {
      _enviandoUbicacion = true;
      _error = null;
    });
    try {
      await _trackingService.sendLocation(
        tripId: _tripIdActual,
        driverId: widget.driverId,
        latitude: -0.7856,
        longitude: -80.2367,
        consentGranted: _consentimientoUbicacion,
      );
      if (!mounted) return;
      setState(() {
        _enviandoUbicacion = false;
        _ultimoEnvio = 'Ubicación enviada correctamente';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviandoUbicacion = false;
        _error = 'No se pudo enviar la ubicación. Se reintentará al recuperar conexión.';
      });
    }
  }

  (String, Color, IconData) _infoEstado() {
    return switch (_estado) {
      'en_curso' => ('En curso', TosabusColors.verdeExito, Icons.directions_bus),
      'completado' => ('Completado', TosabusColors.grisMusgo, Icons.flag),
      'cancelado' => ('Cancelado', TosabusColors.rojo, Icons.cancel),
      _ => ('Programado', TosabusColors.azulCielo, Icons.schedule),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (tituloEstado, colorEstado, iconoEstado) = _infoEstado();

    return Scaffold(
      backgroundColor: widget.showAppBar ? null : Colors.transparent,
      appBar: widget.showAppBar ? AppBar(title: const Text('Control de viaje')) : null,
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, widget.showAppBar ? 16 : 68, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(iconoEstado, size: 48, color: colorEstado),
                    const SizedBox(height: 12),
                    Text(
                      tituloEstado,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: colorEstado,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _gpsActivo ? Icons.gps_fixed : Icons.gps_off,
                          size: 18,
                          color: _gpsActivo
                              ? TosabusColors.verdeExito
                              : TosabusColors.grisMusgo,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _gpsActivo
                              ? 'Envío de ubicación: Activo'
                              : 'Envío de ubicación: Detenido',
                          style: const TextStyle(
                            color: TosabusColors.carbonVerdoso,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_regresoTripId != null) ...[
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Tramo del recorrido',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: TosabusColors.carbonVerdoso,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: Text('Ida: $_origen → $_destino'),
                              selected: !_esRegreso,
                              onSelected: (_) => setState(() {
                                _esRegreso = false;
                                _error = null;
                              }),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              label: Text('Regreso: $_destino → $_origen'),
                              selected: _esRegreso,
                              onSelected: (_) => setState(() {
                                _esRegreso = true;
                                _error = null;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              margin: EdgeInsets.zero,
              child: SwitchListTile(
                value: _consentimientoUbicacion,
                activeThumbColor: TosabusColors.verdeTosaBus,
                title: const Text(
                  'Compartir ubicación GPS',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Solo se comparte mientras el viaje esté en curso.',
                ),
                onChanged: _estado == 'completado' || _estado == 'cancelado'
                    ? null
                    : (valor) =>
                        setState(() => _consentimientoUbicacion = valor),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: ExpansionTile(
                leading: const Icon(
                  Icons.info_outline,
                  color: TosabusColors.azulCielo,
                ),
                title: const Text('Detalles del viaje'),
                children: [
                  ListTile(
                    title: const Text('ID del viaje'),
                    subtitle: Text(_tripIdActual),
                  ),
                  ListTile(
                    title: const Text('Recorrido'),
                    subtitle: Text(
                      widget.routeName?.isNotEmpty == true
                          ? widget.routeName!
                          : _etiquetaRecorridoActual,
                    ),
                  ),
                ],
              ),
            ),
            if (_ultimoEnvio != null) ...[
              const SizedBox(height: 12),
              Text(
                _ultimoEnvio!,
                style: const TextStyle(
                  color: TosabusColors.verdeExito,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  color: TosabusColors.rojo,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (_estado == 'programado')
              ElevatedButton.icon(
                onPressed: _cargando ? null : _iniciarViaje,
                icon: const Icon(Icons.play_arrow),
                label: Text(_cargando ? 'Iniciando...' : 'Iniciar viaje'),
              )
            else if (_estado == 'en_curso') ...[
              OutlinedButton.icon(
                onPressed: (!_gpsActivo || _enviandoUbicacion)
                    ? null
                    : _enviarUbicacion,
                icon: const Icon(Icons.my_location),
                label: Text(
                  _enviandoUbicacion
                      ? 'Enviando ubicación...'
                      : 'Enviar ubicación ahora',
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: _cargando ? null : _finalizarViaje,
                style: ElevatedButton.styleFrom(
                  backgroundColor: TosabusColors.rojo,
                  foregroundColor: TosabusColors.blanco,
                ),
                icon: const Icon(Icons.stop),
                label: Text(_cargando ? 'Finalizando...' : 'Finalizar viaje'),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                color: TosabusColors.cremaVerdoso,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.navigation,
                            color: TosabusColors.verdeTosaBus,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'En ruta: $_etiquetaRecorridoActual',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: TosabusColors.carbonVerdoso,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => BusMapScreen(
                                tripId: _tripIdActual,
                                routeId: _routeId,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.map),
                        label: const Text('Ver mapa del recorrido'),
                      ),
                    ],
                  ),
                ),
              ),
            ] else if (_estado == 'completado') ...[
              if (!_esRegreso && _regresoTripId != null) ...[
                ElevatedButton.icon(
                  onPressed: () => setState(() {
                    _esRegreso = true;
                    _error = null;
                  }),
                  icon: const Icon(Icons.swap_horiz),
                  label: Text('Iniciar viaje de regreso ($_destino → $_origen)'),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: _cargando ? null : _reiniciarViaje,
                icon: const Icon(Icons.replay),
                label: Text(
                  _cargando ? 'Reiniciando...' : 'Volver a hacer este viaje',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
