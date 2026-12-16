import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/core/widgets/tosabus_animations.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';
import 'package:tosabus_mobile/features/bookings/ticket_screen.dart';
import 'package:tosabus_mobile/features/tracking/bus_map_screen.dart';

/// Historial de viajes del pasajero con acceso directo al mapa (Salida -> Llegada).
class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({
    super.key,
    required this.passengerId,
    this.bookingService,
    this.showAppBar = true,
  });

  final String passengerId;
  final BookingService? bookingService;
  final bool showAppBar;

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  late final BookingService _service;
  List<Ticket> _boletos = const [];
  Map<String, Map<String, String>> _viajesDetalle = const {};
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.bookingService ?? BookingService();
    _cargarMisViajes();
  }

  String _formatearFecha(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${dt.year} · $hh:$min';
  }

  Future<void> _cargarMisViajes() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final boletos = await _service.listTickets(passengerId: widget.passengerId);
      final detalles = <String, Map<String, String>>{};

      try {
        final viajes = await _service.api.getList('/trips');
        final rutas = await _service.api.getList('/routes');
        final rutasPorId = <String, Map<String, dynamic>>{};
        for (final r in rutas) {
          if (r is Map && r['id'] != null) {
            rutasPorId[r['id'].toString()] = Map<String, dynamic>.from(r);
          }
        }
        for (final v in viajes) {
          if (v is Map && v['id'] != null) {
            final vId = v['id'].toString();
            final rutaId = (v['rutaId'] ?? v['ruta_id'])?.toString() ?? '';
            final ruta = rutasPorId[rutaId];
            final origen = ruta?['origen']?.toString() ?? '';
            final destino = ruta?['destino']?.toString() ?? '';
            detalles[vId] = {
              'rutaId': rutaId,
              'nombre': ruta?['nombre']?.toString() ?? 'Viaje TosaBus',
              'trayecto':
                  (origen.isNotEmpty && destino.isNotEmpty) ? '$origen → $destino' : '',
              'salida': _formatearFecha(v['fechaHoraSalida']?.toString() ?? ''),
              'llegada': _formatearFecha(v['fechaHoraLlegada']?.toString() ?? ''),
            };
          }
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _boletos = boletos;
        _viajesDetalle = detalles;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar tu historial de viajes.';
        _cargando = false;
      });
    }
  }

  Color _colorEstado(TicketStatus status) {
    return switch (status) {
      TicketStatus.reservado ||
      TicketStatus.pendienteEfectivo => TosabusColors.naranja,
      TicketStatus.pagado || TicketStatus.emitido => TosabusColors.verdeExito,
      TicketStatus.usado => TosabusColors.grisMusgo,
      TicketStatus.cancelado || TicketStatus.expirado => TosabusColors.rojo,
      TicketStatus.desconocido => TosabusColors.grisMusgo,
    };
  }

  Future<void> _eliminarDelHistorial(Ticket boleto) async {
    try {
      await _service.deleteTicket(boleto.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Viaje eliminado del historial'),
          backgroundColor: TosabusColors.verdeExito,
        ),
      );
      await _cargarMisViajes();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo eliminar el viaje del historial'),
          backgroundColor: TosabusColors.rojo,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.showAppBar ? null : Colors.transparent,
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text('Mis viajes'),
              actions: [
                IconButton(
                  onPressed: _cargando ? null : _cargarMisViajes,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Actualizar',
                ),
              ],
            )
          : null,
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: TosabusColors.rojo,
                          size: 40,
                        ),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _cargarMisViajes,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : _boletos.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Aún no tienes viajes registrados. Compra un boleto desde Rutas para verlo aquí.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: TosabusColors.grisMusgo),
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _cargarMisViajes,
                      child: ListView.builder(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          widget.showAppBar ? 16 : 68,
                          16,
                          16,
                        ),
                        itemCount: _boletos.length,
                        itemBuilder: (context, index) {
                          final boleto = _boletos[index];
                          final info = _viajesDetalle[boleto.journeyId];
                          final rutaId = info?['rutaId'] ?? '';
                          final nombreRuta = info?['nombre'] ?? 'Viaje TosaBus';
                          final trayecto = info?['trayecto'] ?? '';
                          final salida = info?['salida'] ?? '';
                          final llegada = info?['llegada'] ?? '';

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
                                        size: 40,
                                        iconSize: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          nombreRuta,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: TosabusColors.carbonVerdoso,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        boleto.status.label,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _colorEstado(boleto.status),
                                        ),
                                      ),
                                      if (boleto.isPast)
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 20,
                                            color: TosabusColors.rojo,
                                          ),
                                          tooltip: 'Eliminar del historial',
                                          onPressed: () =>
                                              _eliminarDelHistorial(boleto),
                                        ),
                                    ],
                                  ),
                                  if (trayecto.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      trayecto,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: TosabusColors.verdeBosque,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    boleto.locationLabel,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: TosabusColors.carbonVerdoso,
                                    ),
                                  ),
                                  if (salida.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Salida: $salida${llegada.isNotEmpty ? ' · Llegada: $llegada' : ''}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: TosabusColors.grisMusgo,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: rutaId.isEmpty
                                              ? null
                                              : () {
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute<void>(
                                                      builder: (_) =>
                                                          BusMapScreen(
                                                        tripId: boleto.journeyId,
                                                        routeId: rutaId,
                                                      ),
                                                    ),
                                                  );
                                                },
                                          icon: const Icon(Icons.map, size: 18),
                                          label: const FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              'Ver mapa (Salida → Llegada)',
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        onPressed: () async {
                                          await Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => TicketScreen(
                                                ticket: boleto,
                                                bookingService: _service,
                                                mostrarSeguimiento: false,
                                              ),
                                            ),
                                          );
                                          if (mounted) {
                                            await _cargarMisViajes();
                                          }
                                        },
                                        child: const Text('Ver boleto'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          );
                        },
                      ),
                    ),
    );
  }
}
