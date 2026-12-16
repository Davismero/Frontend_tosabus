import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';
import 'package:tosabus_mobile/features/payments/payment_screen.dart';

class _SeleccionReserva {
  const _SeleccionReserva({
    this.paradaOrigenId,
    this.paradaDestinoId,
    required this.categoriaTarifa,
    required this.montoFinal,
  });

  final String? paradaOrigenId;
  final String? paradaDestinoId;
  final String categoriaTarifa;
  final double montoFinal;
}

Future<double> _consultarTarifaTramo({
  required BookingService service,
  required String routeId,
  required String origenId,
  required String destinoId,
  required double respaldo,
}) async {
  try {
    final hoy = DateTime.now().toIso8601String().split('T').first;
    final res = await service.api.getMap(
      '/fares/tramo',
      queryParameters: {
        'rutaId': routeId,
        'paradaOrigenId': origenId,
        'paradaDestinoId': destinoId,
        'fecha': hoy,
      },
    );
    final valor = double.tryParse(res['precio']?.toString() ?? '');
    if (valor != null && valor > 0) return valor;
  } catch (_) {
    // Usa el precio base del viaje si no hay tarifa específica para el sub-tramo.
  }
  return respaldo;
}

Future<_SeleccionReserva?> _pedirTramoYCategoria({
  required BuildContext context,
  required BookingService service,
  required String routeId,
  required String routeName,
  required double precioBaseViaje,
}) async {
  List<Map<String, dynamic>> paradas = const [];
  try {
    final raw = await service.api.getList('/routes/$routeId/stops');
    paradas = raw
        .whereType<Map>()
        .map((p) => Map<String, dynamic>.from(p))
        .toList()
      ..sort(
        (a, b) =>
            ((a['orden'] as num?) ?? 0).compareTo((b['orden'] as num?) ?? 0),
      );
  } catch (_) {
    paradas = const [];
  }

  if (!context.mounted) return null;

  String? origenId = paradas.length >= 2 ? paradas.first['id']?.toString() : null;
  String? destinoId = paradas.length >= 2 ? paradas.last['id']?.toString() : null;
  String categoria = 'general';
  double precioBaseTramo = precioBaseViaje;
  bool calculando = false;

  if (origenId != null && destinoId != null && origenId != destinoId) {
    precioBaseTramo = await _consultarTarifaTramo(
      service: service,
      routeId: routeId,
      origenId: origenId,
      destinoId: destinoId,
      respaldo: precioBaseViaje,
    );
  }

  if (!context.mounted) return null;

  return showDialog<_SeleccionReserva>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setStateDialog) {
        final montoFinal = categoria == 'medio_pasaje'
            ? (precioBaseTramo * 0.5)
            : precioBaseTramo;

        Future<void> actualizarTramo(String? nuevoOrigen, String? nuevoDestino) async {
          if (nuevoOrigen == null ||
              nuevoDestino == null ||
              nuevoOrigen == nuevoDestino) {
            return;
          }
          setStateDialog(() {
            origenId = nuevoOrigen;
            destinoId = nuevoDestino;
            calculando = true;
          });
          final nuevoPrecio = await _consultarTarifaTramo(
            service: service,
            routeId: routeId,
            origenId: nuevoOrigen,
            destinoId: nuevoDestino,
            respaldo: precioBaseViaje,
          );
          if (!ctx.mounted) return;
          setStateDialog(() {
            precioBaseTramo = nuevoPrecio;
            calculando = false;
          });
        }

        final idxOrigen = paradas.indexWhere(
          (p) => p['id']?.toString() == origenId,
        );
        final destinosValidos = idxOrigen >= 0
            ? paradas.sublist(idxOrigen + 1)
            : paradas;

        return AlertDialog(
          title: Text(
            routeName.isNotEmpty ? routeName : 'Detalle de tu pasaje',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (paradas.length >= 2) ...[
                  const Text(
                    'Sector / Tramo del viaje',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: TosabusColors.grisMusgo,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: origenId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Subes en',
                      isDense: true,
                    ),
                    items: paradas
                        .sublist(0, paradas.length - 1)
                        .map(
                          (p) => DropdownMenuItem<String>(
                            value: p['id']?.toString(),
                            child: Text(
                              p['nombre']?.toString() ?? 'Parada',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      final nuevoIdx = paradas.indexWhere(
                        (p) => p['id']?.toString() == val,
                      );
                      final siguiente = (nuevoIdx >= 0 && nuevoIdx + 1 < paradas.length)
                          ? paradas.last['id']?.toString()
                          : destinoId;
                      actualizarTramo(val, siguiente);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: destinosValidos.any(
                      (p) => p['id']?.toString() == destinoId,
                    )
                        ? destinoId
                        : destinosValidos.last['id']?.toString(),
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Bajas en',
                      isDense: true,
                    ),
                    items: destinosValidos
                        .map(
                          (p) => DropdownMenuItem<String>(
                            value: p['id']?.toString(),
                            child: Text(
                              p['nombre']?.toString() ?? 'Parada',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => actualizarTramo(origenId, val),
                  ),
                  const SizedBox(height: 14),
                ],
                const Text(
                  'Categoría de pasajero',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: TosabusColors.grisMusgo,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(
                      value: 'general',
                      label: Text('General', style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment<String>(
                      value: 'medio_pasaje',
                      label: Text(
                        'Niño / Mayor 50%',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                  selected: {categoria},
                  onSelectionChanged: (sel) {
                    setStateDialog(() => categoria = sel.first);
                  },
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: TosabusColors.cremaVerdoso,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: TosabusColors.grisBorde),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total a pagar',
                            style: TextStyle(
                              fontSize: 12,
                              color: TosabusColors.grisMusgo,
                            ),
                          ),
                          if (categoria == 'medio_pasaje')
                            const Text(
                              'Aplica medio pasaje (-50%)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: TosabusColors.verdeTosaBus,
                              ),
                            ),
                        ],
                      ),
                      calculando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              '\$${montoFinal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: TosabusColors.verdeTosaBus,
                              ),
                            ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: calculando
                  ? null
                  : () => Navigator.of(ctx).pop(
                        _SeleccionReserva(
                          paradaOrigenId: origenId,
                          paradaDestinoId: destinoId,
                          categoriaTarifa: categoria,
                          montoFinal: double.parse(montoFinal.toStringAsFixed(2)),
                        ),
                      ),
              child: const Text('Continuar'),
            ),
          ],
        );
      },
    ),
  );
}

/// Asigna automáticamente el primer asiento libre en el backend y redirige al pago.
/// Si se indica [routeId], permite elegir tramo y categoría (general / medio pasaje 50%).
Future<void> reservarYRedirigirAPago({
  required BuildContext context,
  required String journeyId,
  required String passengerId,
  required double amount,
  String? routeId,
  String routeName = '',
  BookingService? bookingService,
}) async {
  final service = bookingService ?? BookingService();
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);

  String? paradaOrigenId;
  String? paradaDestinoId;
  String categoriaTarifa = 'general';
  double montoFinal = amount;

  if (routeId != null && routeId.isNotEmpty) {
    final seleccion = await _pedirTramoYCategoria(
      context: context,
      service: service,
      routeId: routeId,
      routeName: routeName,
      precioBaseViaje: amount,
    );
    if (seleccion == null || !context.mounted) return;
    paradaOrigenId = seleccion.paradaOrigenId;
    paradaDestinoId = seleccion.paradaDestinoId;
    categoriaTarifa = seleccion.categoriaTarifa;
    montoFinal = seleccion.montoFinal;
  }

  try {
    final Ticket ticket = await service.reserveSeat(
      journeyId: journeyId,
      passengerId: passengerId,
      asignacionAutomatica: true,
      paradaOrigenId: paradaOrigenId,
      paradaDestinoId: paradaDestinoId,
      categoriaTarifa: categoriaTarifa,
    );
    if (!context.mounted) return;
    final montoTicket = ticket.precioPagado ?? montoFinal;
    messenger.showSnackBar(
      SnackBar(
        content: Text('${ticket.locationLabel} asignado automáticamente.'),
        backgroundColor: TosabusColors.verdeExito,
      ),
    );
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => PaymentScreen(ticket: ticket, amount: montoTicket),
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    final viajarDePie = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Asientos llenos'),
        content: const Text(
          'Todos los asientos están ocupados en este viaje. ¿Deseas reservar un cupo numerado de pie?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sí, viajar de pie'),
          ),
        ],
      ),
    );
    if (viajarDePie != true || !context.mounted) return;
    try {
      final ticketDePie = await service.reserveSeat(
        journeyId: journeyId,
        passengerId: passengerId,
        tipoUbicacion: 'de_pie',
        paradaOrigenId: paradaOrigenId,
        paradaDestinoId: paradaDestinoId,
        categoriaTarifa: categoriaTarifa,
      );
      if (!context.mounted) return;
      final montoTicket = ticketDePie.precioPagado ?? montoFinal;
      messenger.showSnackBar(
        SnackBar(
          content: Text('${ticketDePie.locationLabel} asignado automáticamente.'),
          backgroundColor: TosabusColors.verdeExito,
        ),
      );
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => PaymentScreen(ticket: ticketDePie, amount: montoTicket),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No hay cupos disponibles en este viaje.'),
          backgroundColor: TosabusColors.rojo,
        ),
      );
    }
  }
}
