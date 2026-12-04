import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/trips/trips_service.dart';

/// Pantalla de control de viaje del conductor (T-22, RF-23).
/// Al iniciar, el viaje pasa a `en_curso` y se activa el envío de ubicación;
/// al finalizar, pasa a `completado` y el envío se detiene.
class DriverTripScreen extends StatefulWidget {
  const DriverTripScreen({
    super.key,
    required this.tripId,
    this.initialStatus = 'programado',
    this.tripsService,
  });

  final String tripId;
  final String initialStatus;
  final TripsService? tripsService;

  @override
  State<DriverTripScreen> createState() => _DriverTripScreenState();
}

class _DriverTripScreenState extends State<DriverTripScreen> {
  late final TripsService _service;
  late String _estado;
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.tripsService ?? TripsService();
    _estado = widget.initialStatus;
  }

  bool get _gpsActivo => _estado == 'en_curso';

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
            if (_error != null) ...[
              const SizedBox(height: 16),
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
            else if (_estado == 'en_curso')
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
        ),
      ),
    );
  }
}
