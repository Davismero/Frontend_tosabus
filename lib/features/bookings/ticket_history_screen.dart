import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';
import 'package:tosabus_mobile/features/bookings/ticket_screen.dart';

/// Filtro visual del historial de boletos (T-19, RF-15).
enum TicketHistoryFilter {
  todos('Todos'),
  proximos('Próximos'),
  pasados('Pasados');

  const TicketHistoryFilter(this.label);
  final String label;
}

/// Pantalla de historial de boletos próximos y pasados con su estado (T-19, RF-15).
class TicketHistoryScreen extends StatefulWidget {
  const TicketHistoryScreen({
    super.key,
    required this.passengerId,
    this.bookingService,
    this.showAppBar = true,
  });

  final String passengerId;
  final BookingService? bookingService;
  final bool showAppBar;

  @override
  State<TicketHistoryScreen> createState() => _TicketHistoryScreenState();
}

class _TicketHistoryScreenState extends State<TicketHistoryScreen> {
  static const int _diasRetencionHistorial = 15;

  late final BookingService _service;
  List<Ticket> _boletos = const [];
  Map<String, Map<String, String>> _viajesDetalle = const {};
  TicketHistoryFilter _filtro = TicketHistoryFilter.todos;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.bookingService ?? BookingService();
    _cargarHistorial();
  }

  int _diasRestantes(Ticket boleto) {
    final ref = boleto.usedAt ?? boleto.createdAt;
    if (ref == null) return _diasRetencionHistorial;
    final transcurridos = DateTime.now().difference(ref).inDays;
    return (_diasRetencionHistorial - transcurridos).clamp(0, _diasRetencionHistorial);
  }

  Future<void> _cargarHistorial() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final lista = await _service.listTickets(passengerId: widget.passengerId);
      final vigentes = <Ticket>[];
      for (final b in lista) {
        if (b.isPast && _diasRestantes(b) <= 0) {
          // Limpia automáticamente boletos inactivos con más de 15 días.
          try {
            await _service.deleteTicket(b.id);
          } catch (_) {}
          continue;
        }
        vigentes.add(b);
      }

      final detallePorViaje = <String, Map<String, String>>{};
      try {
        final viajes = await _service.api.getList('/trips');
        final rutas = await _service.api.getList('/routes');
        final rutasPorId = <String, Map<String, dynamic>>{};
        for (final r in rutas) {
          if (r is Map && r['id'] != null && r['nombre'] != null) {
            rutasPorId[r['id'].toString()] = Map<String, dynamic>.from(r);
          }
        }
        for (final v in viajes) {
          if (v is Map && v['id'] != null && v['rutaId'] != null) {
            final vId = v['id'].toString();
            final ruta = rutasPorId[v['rutaId'].toString()];
            final salidaDt = DateTime.tryParse(
              v['fechaHoraSalida']?.toString() ?? '',
            )?.toLocal();
            final fechaTxt = salidaDt != null
                ? '${salidaDt.day.toString().padLeft(2, '0')}/${salidaDt.month.toString().padLeft(2, '0')}/${salidaDt.year} · ${salidaDt.hour.toString().padLeft(2, '0')}:${salidaDt.minute.toString().padLeft(2, '0')}'
                : '';
            detallePorViaje[vId] = {
              'ruta': ruta?['nombre']?.toString() ?? 'Ruta TosaBus',
              'fecha': fechaTxt,
            };
          }
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _boletos = vigentes;
        _viajesDetalle = detallePorViaje;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar el historial de boletos.';
        _cargando = false;
      });
    }
  }

  Future<void> _confirmarEliminar(Ticket boleto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar del historial'),
        content: Text(
          '¿Deseas eliminar el boleto del asiento ${boleto.seatNumber} de tu historial?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: TosabusColors.rojo,
              foregroundColor: TosabusColors.blanco,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    try {
      await _service.deleteTicket(boleto.id);
      if (!mounted) return;
      setState(() {
        _boletos = _boletos.where((b) => b.id != boleto.id).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Boleto eliminado del historial'),
          backgroundColor: TosabusColors.verdeExito,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo eliminar el boleto.'),
          backgroundColor: TosabusColors.rojo,
        ),
      );
    }
  }

  List<Ticket> get _boletosFiltrados {
    switch (_filtro) {
      case TicketHistoryFilter.todos:
        return _boletos;
      case TicketHistoryFilter.proximos:
        return _boletos.where((b) => b.isUpcoming).toList();
      case TicketHistoryFilter.pasados:
        return _boletos.where((b) => b.isPast).toList();
    }
  }

  (Color, IconData) _estiloEstado(TicketStatus status) {
    return switch (status) {
      TicketStatus.reservado => (TosabusColors.naranja, Icons.schedule),
      TicketStatus.pendienteEfectivo => (
        TosabusColors.naranja,
        Icons.payments_outlined,
      ),
      TicketStatus.pagado ||
      TicketStatus.emitido => (TosabusColors.verdeExito, Icons.check_circle),
      TicketStatus.usado => (TosabusColors.grisMusgo, Icons.history),
      TicketStatus.cancelado => (TosabusColors.rojo, Icons.cancel),
      TicketStatus.expirado => (TosabusColors.rojo, Icons.timer_off),
      TicketStatus.desconocido => (TosabusColors.grisMusgo, Icons.help_outline),
    };
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _boletosFiltrados;

    return Scaffold(
      backgroundColor: widget.showAppBar ? null : Colors.transparent,
      appBar: widget.showAppBar
          ? AppBar(title: const Text('Historial de boletos'))
          : null,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              widget.showAppBar ? 16 : 68,
              16,
              8,
            ),
            child: Row(
              children: TicketHistoryFilter.values.map((opcion) {
                final seleccionado = _filtro == opcion;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(opcion.label),
                    selected: seleccionado,
                    onSelected: (_) => setState(() => _filtro = opcion),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _cargando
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
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: TosabusColors.carbonVerdoso,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _cargarHistorial,
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filtrados.isEmpty
                        ? const Center(
                            child: Text(
                              'No hay boletos para mostrar en esta categoría',
                              style: TextStyle(color: TosabusColors.grisMusgo),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _cargarHistorial,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtrados.length,
                              itemBuilder: (context, index) {
                                final boleto = filtrados[index];
                                final (color, icon) = _estiloEstado(boleto.status);
                                final esInactivo = boleto.isPast;
                                final diasRestantes = _diasRestantes(boleto);
                                final info = _viajesDetalle[boleto.journeyId];
                                final rutaTxt = info?['ruta'];
                                final fechaTxt = info?['fecha'];
                                final etiqueta = boleto.isStanding
                                    ? 'De pie #${boleto.standingNumber ?? 1}'
                                    : 'Asiento ${boleto.seatNumber}';
                                final titulo = rutaTxt != null
                                    ? '$etiqueta · $rutaTxt'
                                    : etiqueta;
                                final subtitulo = esInactivo
                                    ? '${boleto.status.label} • Se elimina en $diasRestantes días'
                                    : [
                                        boleto.status.label,
                                        if (fechaTxt != null && fechaTxt.isNotEmpty)
                                          fechaTxt,
                                      ].join(' · ');
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: ListTile(
                                    leading: Icon(icon, color: color),
                                    title: Text(
                                      titulo,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: TosabusColors.carbonVerdoso,
                                      ),
                                    ),
                                    subtitle: Text(
                                      subtitulo,
                                      style: const TextStyle(
                                        color: TosabusColors.grisMusgo,
                                      ),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (esInactivo)
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: TosabusColors.rojo,
                                            ),
                                            tooltip: 'Eliminar del historial',
                                            onPressed: () =>
                                                _confirmarEliminar(boleto),
                                          ),
                                        const Icon(Icons.chevron_right),
                                      ],
                                    ),
                                    onTap: () async {
                                      await Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => TicketScreen(
                                            ticket: boleto,
                                            bookingService: _service,
                                          ),
                                        ),
                                      );
                                      _cargarHistorial();
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
