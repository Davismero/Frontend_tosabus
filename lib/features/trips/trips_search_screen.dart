import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/bookings/auto_booking_flow.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';
import 'package:tosabus_mobile/features/trips/trips_service.dart';

/// Pantalla de búsqueda de viajes por origen, destino y fecha (T-14, RF-06).
class TripsSearchScreen extends StatefulWidget {
  final TripsService? tripsService;
  final RoutesService? routesService;
  final String passengerId;

  const TripsSearchScreen({
    super.key,
    this.tripsService,
    this.routesService,
    this.passengerId = 'pasajero-demo-1',
  });

  @override
  State<TripsSearchScreen> createState() => _TripsSearchScreenState();
}

class _TripsSearchScreenState extends State<TripsSearchScreen> {
  late final TripsService _service;
  late final RoutesService _routesService;

  List<dynamic> _viajes = const [];
  List<String> _origenes = const [];
  List<String> _destinos = const [];
  Map<String, String> _nombresRutas = const {};

  bool _cargandoRutas = true;
  bool _cargando = false;
  bool _reservando = false;
  bool _busquedaRealizada = false;
  String? _origenSeleccionado;
  String? _destinoSeleccionado;
  DateTime? _fechaSeleccionada;

  @override
  void initState() {
    super.initState();
    _service = widget.tripsService ?? TripsService();
    _routesService = widget.routesService ?? RoutesService();
    _cargarRutas();
  }

  Future<void> _cargarRutas() async {
    try {
      final rutas = await _routesService.list();
      final origenesSet = <String>{};
      final destinosSet = <String>{};
      final nombres = <String, String>{};

      for (final item in rutas) {
        if (item is Map<String, dynamic>) {
          final id = item['id'] as String?;
          final nombre = item['nombre'] as String?;
          final origen = item['origen'] as String?;
          final destino = item['destino'] as String?;
          if (id != null && nombre != null) {
            nombres[id] = nombre;
          }
          if (origen != null && origen.trim().isNotEmpty) {
            origenesSet.add(origen.trim());
          }
          if (destino != null && destino.trim().isNotEmpty) {
            destinosSet.add(destino.trim());
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _origenes = origenesSet.toList()..sort();
        _destinos = destinosSet.toList()..sort();
        _nombresRutas = nombres;
        _cargandoRutas = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargandoRutas = false);
    }
  }

  Future<void> _buscarViajes() async {
    if (_origenSeleccionado == null ||
        _destinoSeleccionado == null ||
        _fechaSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seleccione origen, destino y fecha'),
          backgroundColor: TosabusColors.naranja,
        ),
      );
      return;
    }

    if (_origenSeleccionado == _destinoSeleccionado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El origen y destino no pueden ser iguales'),
          backgroundColor: TosabusColors.naranja,
        ),
      );
      return;
    }

    setState(() {
      _cargando = true;
      _busquedaRealizada = true;
    });

    try {
      final fecha = _fechaSeleccionada!.toIso8601String().split('T').first;
      final lista = await _service.search(
        origen: _origenSeleccionado!,
        destino: _destinoSeleccionado!,
        fecha: fecha,
      );
      if (!mounted) return;
      setState(() => _viajes = lista);
    } catch (e) {
      if (!mounted) return;
      setState(() => _viajes = const []);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al buscar viajes: $e'),
          backgroundColor: TosabusColors.rojo,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  String _formatearFechaHora(Object? valor) {
    final texto = valor?.toString() ?? '';
    final dt = DateTime.tryParse(texto)?.toLocal();
    if (dt == null) return texto.isEmpty ? 'N/D' : texto;
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${dt.year} · $hh:$min';
  }

  Future<void> _solicitarBoletoAutomatico(Map<String, dynamic> viaje) async {
    final viajeId = viaje['id']?.toString() ?? '';
    if (viajeId.isEmpty || _reservando) return;
    final precioNum = double.tryParse(viaje['precio']?.toString() ?? '') ?? 1.25;

    setState(() => _reservando = true);
    await reservarYRedirigirAPago(
      context: context,
      journeyId: viajeId,
      passengerId: widget.passengerId,
      amount: precioNum,
    );
    if (mounted) {
      setState(() => _reservando = false);
    }
  }

  Future<void> _seleccionarFecha(BuildContext context) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (fecha != null) {
      setState(() => _fechaSeleccionada = fecha);
    }
  }

  String _nombreViaje(Map<String, dynamic> viaje, int index) {
    final ruta = viaje['ruta'];
    if (ruta is Map && ruta['nombre'] is String) {
      return ruta['nombre'] as String;
    }
    final rutaId = viaje['rutaId'] as String?;
    if (rutaId != null && _nombresRutas.containsKey(rutaId)) {
      return _nombresRutas[rutaId]!;
    }
    return 'Viaje ${index + 1}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar viajes')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Buscar viajes',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: TosabusColors.carbonVerdoso,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Seleccione origen, destino y fecha para encontrar viajes disponibles',
              style: TextStyle(
                fontSize: 14,
                color: TosabusColors.grisMusgo,
              ),
            ),
            const SizedBox(height: 24),
            if (_cargandoRutas)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_origenes.isEmpty || _destinos.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No se pudieron cargar las rutas disponibles.',
                  style: TextStyle(color: TosabusColors.grisMusgo),
                ),
              )
            else ...[
              DropdownButtonFormField<String>(
                initialValue: _origenSeleccionado,
                decoration: const InputDecoration(
                  labelText: 'Origen',
                  hintText: 'Seleccione ciudad de origen',
                  prefixIcon: Icon(Icons.location_on),
                ),
                items: _origenes.map((origen) {
                  return DropdownMenuItem(
                    value: origen,
                    child: Text(origen),
                  );
                }).toList(),
                onChanged: (valor) =>
                    setState(() => _origenSeleccionado = valor),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _destinoSeleccionado,
                decoration: const InputDecoration(
                  labelText: 'Destino',
                  hintText: 'Seleccione ciudad de destino',
                  prefixIcon: Icon(Icons.location_on),
                ),
                items: _destinos.map((destino) {
                  return DropdownMenuItem(
                    value: destino,
                    child: Text(destino),
                  );
                }).toList(),
                onChanged: (valor) =>
                    setState(() => _destinoSeleccionado = valor),
              ),
            ],
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Fecha de viaje'),
              subtitle: Text(
                _fechaSeleccionada == null
                    ? 'Seleccione una fecha'
                    : '${_fechaSeleccionada!.day}/${_fechaSeleccionada!.month}/${_fechaSeleccionada!.year}',
              ),
              onTap: () => _seleccionarFecha(context),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _cargando ? null : _buscarViajes,
              child: _cargando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Buscar viajes'),
            ),
            const SizedBox(height: 24),
            if (_cargando)
              const Center(child: CircularProgressIndicator())
            else if (_busquedaRealizada && _viajes.isEmpty)
              const Center(
                child: Text('No hay viajes disponibles para esta búsqueda'),
              )
            else if (_viajes.isNotEmpty) ...[
              const Text(
                'Viajes disponibles',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: TosabusColors.carbonVerdoso,
                ),
              ),
              const SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _viajes.length,
                itemBuilder: (context, index) {
                  final viaje = Map<String, dynamic>.from(
                    _viajes[index] as Map,
                  );
                  final salida = _formatearFechaHora(
                    viaje['fechaHoraSalida'] ?? viaje['horario']?['hora_salida'],
                  );
                  final llegada = _formatearFechaHora(
                    viaje['fechaHoraLlegada'] ?? viaje['horario']?['hora_llegada'],
                  );
                  final precio = viaje['precio'] ?? 'N/D';
                  final moneda = viaje['moneda'] ?? 'USD';
                  final viajeId = viaje['id'] as String? ?? '';

                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.directions_bus),
                      title: Text(_nombreViaje(viaje, index)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Salida: $salida'),
                          Text('Llegada: $llegada'),
                          Text('Precio: \$$precio $moneda'),
                        ],
                      ),
                      trailing: _reservando
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: (viajeId.isEmpty || _reservando)
                          ? null
                          : () => _solicitarBoletoAutomatico(viaje),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
