import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/tracking/tracking_service.dart';
import 'package:tosabus_mobile/features/trips/trips_service.dart';

/// Pantalla de control de viaje del conductor (T-22, T-23, RF-23, RF-24, RF-28).
/// Al iniciar, el viaje pasa a `en_curso`; el envío de ubicación requiere
/// consentimiento explícito del conductor y se detiene al finalizar el viaje.
class DriverTripScreen extends StatefulWidget {
  const DriverTripScreen({
    super.key,
    required this.tripId,
    this.driverId = 'conductor-demo-1',
    this.initialStatus = 'programado',
    this.tripsService,
    this.trackingService,
  });

  final String tripId;
  final String driverId;
  final String initialStatus;
  final TripsService? tripsService;
  final TrackingService? trackingService;

  @override
  State<DriverTripScreen> createState() => _DriverTripScreenState();
}

class _DriverTripScreenState extends State<DriverTripScreen> {
  late final TripsService _service;
  late final TrackingService _trackingService;
  late String _estado;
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
    _estado = widget.initialStatus;
  }

  bool get _gpsActivo => _estado == 'en_curso' && _consentimientoUbicacion;

  Future<void> _iniciarViaje() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final res = await _service.startTrip(widget.tripId);
      if (!mounted) return;
      setState(() {
        _estado = (res['estado'] as String?) ?? 'en_curso';
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = 'No se pudo iniciar el viaje.';
      });
    }
  }

  Future<void> _finalizarViaje() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final res = await _service.finishTrip(widget.tripId);
      if (!mounted) return;
      setState(() {
        _estado = (res['estado'] as String?) ?? 'completado';
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = 'No se pudo finalizar el viaje.';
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
        tripId: widget.tripId,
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
      appBar: AppBar(title: const Text('Control de viaje')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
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
                  'Solo se comparte mientras el viaje esté en curso (RF-28).',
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
                    subtitle: Text(widget.tripId),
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
            const SizedBox(height: 24),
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
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _cargando ? null : _finalizarViaje,
                style: ElevatedButton.styleFrom(
                  backgroundColor: TosabusColors.rojo,
                  foregroundColor: TosabusColors.blanco,
                ),
                icon: const Icon(Icons.stop),
                label: Text(_cargando ? 'Finalizando...' : 'Finalizar viaje'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
