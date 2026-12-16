import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';
import 'package:tosabus_mobile/features/payments/payment_screen.dart';
import 'package:tosabus_mobile/features/tracking/bus_map_screen.dart';

/// Muestra el boleto digital del pasajero con su código QR (T-17, T-18, RF-13, RF-14).
///
/// Si el boleto todavía no tiene QR (reserva sin pago confirmado), la pantalla
/// explica el estado en lugar de inventar un código. Permite cancelar si está activo.
class TicketScreen extends StatefulWidget {
  const TicketScreen({
    super.key,
    required this.ticket,
    this.bookingService,
    this.mostrarSeguimiento = true,
  });

  final Ticket ticket;
  final BookingService? bookingService;
  final bool mostrarSeguimiento;

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  late Ticket _ticket;
  late final BookingService _bookingService;
  bool _cancelando = false;
  String? _rutaId;
  String? _nombreRuta;
  String? _origenDestino;
  String? _fechaHoraSalida;
  String? _fechaHoraLlegada;
  String? _precioTexto;
  String? _duracionEstimada;

  @override
  void initState() {
    super.initState();
    _ticket = widget.ticket;
    _bookingService = widget.bookingService ?? BookingService();
    _cargarInfoViaje();
  }

  Future<void> _cargarInfoViaje() async {
    try {
      final viajes = await _bookingService.api.getList('/trips');
      Map<String, dynamic>? viajeEncontrado;
      for (final item in viajes) {
        if (item is Map && item['id']?.toString() == _ticket.journeyId) {
          viajeEncontrado = Map<String, dynamic>.from(item);
          break;
        }
      }
      if (viajeEncontrado == null || !mounted) return;

      final rutaId =
          (viajeEncontrado['rutaId'] ?? viajeEncontrado['ruta_id'])?.toString();
      String? nombreRuta;
      String? origenDestino;
      if (rutaId != null && rutaId.isNotEmpty) {
        final rutas = await _bookingService.api.getList('/routes');
        for (final r in rutas) {
          if (r is Map && r['id']?.toString() == rutaId) {
            nombreRuta = r['nombre']?.toString();
            final orig = r['origen']?.toString();
            final dest = r['destino']?.toString();
            if (orig != null && dest != null) {
              origenDestino = '$orig → $dest';
            }
            break;
          }
        }
      }

      String? duracion;
      String? salidaTxt;
      String? llegadaTxt;
      final salida = DateTime.tryParse(
        viajeEncontrado['fechaHoraSalida']?.toString() ?? '',
      )?.toLocal();
      final llegada = DateTime.tryParse(
        viajeEncontrado['fechaHoraLlegada']?.toString() ?? '',
      )?.toLocal();
      if (salida != null) {
        salidaTxt =
            '${salida.day.toString().padLeft(2, '0')}/${salida.month.toString().padLeft(2, '0')}/${salida.year} · ${salida.hour.toString().padLeft(2, '0')}:${salida.minute.toString().padLeft(2, '0')}';
      }
      if (llegada != null) {
        llegadaTxt =
            '${llegada.hour.toString().padLeft(2, '0')}:${llegada.minute.toString().padLeft(2, '0')}';
      }
      if (salida != null && llegada != null && llegada.isAfter(salida)) {
        final mins = llegada.difference(salida).inMinutes;
        final horas = mins ~/ 60;
        final resto = mins % 60;
        duracion = horas > 0 ? '$horas h $resto min' : '$resto min';
      }
      final precioBase = _ticket.precioPagado ?? viajeEncontrado['precio'];
      final moneda = viajeEncontrado['moneda']?.toString() ?? 'USD';
      final sufijoTarifa = _ticket.isHalfFare ? ' · Medio pasaje (-50%)' : '';
      final precioTxt = precioBase != null
          ? '\$${precioBase is num ? precioBase.toStringAsFixed(2) : precioBase} $moneda$sufijoTarifa'
          : null;

      if (!mounted) return;
      setState(() {
        _rutaId = rutaId;
        _nombreRuta = nombreRuta;
        _origenDestino = origenDestino;
        _fechaHoraSalida = salidaTxt;
        _fechaHoraLlegada = llegadaTxt;
        _precioTexto = precioTxt;
        _duracionEstimada = duracion;
      });
    } catch (_) {
      // Mantiene la vista del boleto funcional en pruebas sin red.
    }
  }

  Future<void> _confirmarCancelacion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: TosabusColors.naranja,
          size: 40,
        ),
        title: const Text('Cancelar reserva'),
        content: Text(
          '¿Deseas cancelar ${_ticket.locationLabel}? Esta acción liberará el cupo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('No, mantener'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: TosabusColors.rojo,
              foregroundColor: TosabusColors.blanco,
            ),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) {
      return;
    }

    setState(() => _cancelando = true);
    try {
      final actualizado = await _bookingService.cancelBooking(_ticket.id);
      if (!mounted) return;
      setState(() {
        _ticket = actualizado;
        _cancelando = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reserva cancelada y asiento liberado'),
          backgroundColor: TosabusColors.verdeExito,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _cancelando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo cancelar la reserva. Intenta nuevamente.'),
          backgroundColor: TosabusColors.rojo,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi boleto'),
        backgroundColor: TosabusColors.verdeTosaBus,
        foregroundColor: TosabusColors.blanco,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TarjetaAsiento(ticket: _ticket),
              const SizedBox(height: 24),
              _SeccionQr(ticket: _ticket),
              const SizedBox(height: 24),
              _DetallesBoleto(ticket: _ticket),
              if (_rutaId != null && _rutaId!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: TosabusColors.grisBorde),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _nombreRuta ?? 'Viaje seleccionado',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: TosabusColors.carbonVerdoso,
                          ),
                        ),
                        if (_origenDestino != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _origenDestino!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: TosabusColors.verdeBosque,
                            ),
                          ),
                        ],
                        if (_fechaHoraSalida != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.event,
                                size: 16,
                                color: TosabusColors.verdeTosaBus,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Salida: $_fechaHoraSalida${_fechaHoraLlegada != null ? ' · Llegada: $_fechaHoraLlegada' : ''}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: TosabusColors.carbonVerdoso,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (_precioTexto != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.payments_outlined,
                                size: 16,
                                color: TosabusColors.verdeExito,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Tarifa: $_precioTexto',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: TosabusColors.carbonVerdoso,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (_duracionEstimada != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule,
                                size: 16,
                                color: TosabusColors.azulCielo,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Tiempo estimado: $_duracionEstimada',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: TosabusColors.grisMusgo,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (widget.mostrarSeguimiento &&
                            _ticket.status != TicketStatus.cancelado &&
                            _ticket.status != TicketStatus.expirado) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => BusMapScreen(
                                    tripId: _ticket.journeyId,
                                    routeId: _rutaId!,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.map, size: 18),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Ver recorrido en el mapa (Salida → Llegada)',
                                maxLines: 1,
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
              if (_ticket.status == TicketStatus.reservado) ...[
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () async {
                    final actualizado = await Navigator.of(context).push<Ticket>(
                      MaterialPageRoute<Ticket>(
                        builder: (_) => PaymentScreen(
                          ticket: _ticket,
                          abrirBoletoAlFinalizar: false,
                        ),
                      ),
                    );
                    if (actualizado != null && mounted) {
                      setState(() => _ticket = actualizado);
                    }
                  },
                  icon: const Icon(Icons.payment),
                  label: const Text('Pagar boleto'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TosabusColors.verdeTosaBus,
                    foregroundColor: TosabusColors.blanco,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
              if (_ticket.canCancel) ...[
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _cancelando ? null : _confirmarCancelacion,
                  icon: _cancelando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cancel_outlined),
                  label: Text(_cancelando ? 'Cancelando...' : 'Cancelar reserva'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: TosabusColors.rojo,
                    side: const BorderSide(color: TosabusColors.rojo),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Volver'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: TosabusColors.verdeTosaBus,
                  side: const BorderSide(color: TosabusColors.verdeTosaBus),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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

class _TarjetaAsiento extends StatelessWidget {
  const _TarjetaAsiento({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.directions_bus, color: TosabusColors.verdeTosaBus),
                SizedBox(width: 8),
                Text(
                  'TosaBus',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: TosabusColors.verdeTosaBus,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              ticket.isStanding ? 'Pasajero de pie' : 'Asiento',
              style: const TextStyle(
                fontSize: 14,
                color: TosabusColors.grisMusgo,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              ticket.isStanding
                  ? '#${ticket.standingNumber ?? 1}'
                  : '${ticket.seatNumber}',
              style: const TextStyle(
                fontSize: 56,
                height: 1.1,
                fontWeight: FontWeight.bold,
                color: TosabusColors.verdeBosque,
              ),
            ),
            const SizedBox(height: 12),
            _EtiquetaEstado(status: ticket.status),
          ],
        ),
      ),
    );
  }
}

class _EtiquetaEstado extends StatelessWidget {
  const _EtiquetaEstado({required this.status});

  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: TosabusColors.carbonVerdoso,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeccionQr extends StatelessWidget {
  const _SeccionQr({required this.ticket});

  final Ticket ticket;

  /// El QR se muestra cuando el boleto fue emitido, pagado o es voucher en efectivo.
  bool get _mostrarQr =>
      ticket.hasQrCode &&
      (ticket.status == TicketStatus.emitido ||
          ticket.status == TicketStatus.pagado ||
          ticket.status == TicketStatus.pendienteEfectivo);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _mostrarQr ? _buildQr() : _SinQr(status: ticket.status),
      ),
    );
  }

  Widget _buildQr() {
    return Column(
      children: [
        const Text(
          'Escanea este código al abordar',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: TosabusColors.grisMusgo,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: TosabusColors.blanco,
            border: Border.all(color: TosabusColors.grisBorde),
            borderRadius: BorderRadius.circular(12),
          ),
          child: QrImageView(
            data: ticket.qrCode!,
            version: QrVersions.auto,
            size: 220,
            padding: EdgeInsets.zero,
            backgroundColor: TosabusColors.blanco,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: TosabusColors.carbonVerdoso,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: TosabusColors.carbonVerdoso,
            ),
            semanticsLabel: 'Código QR del boleto',
          ),
        ),
        const SizedBox(height: 16),
        Text(
          ticket.qrCode!,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            letterSpacing: 0.5,
            color: TosabusColors.grisMusgo,
          ),
        ),
        if (ticket.canBoard) ...[
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle,
                size: 18,
                color: TosabusColors.verdeExito,
              ),
              SizedBox(width: 6),
              Text(
                'Boleto válido para abordar',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: TosabusColors.verdeExito,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SinQr extends StatelessWidget {
  const _SinQr({required this.status});

  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, color, message) = switch (status) {
      TicketStatus.cancelado => (
        Icons.cancel,
        TosabusColors.rojo,
        'Este boleto fue cancelado y ya no permite abordar.',
      ),
      TicketStatus.usado => (
        Icons.history,
        TosabusColors.grisMusgo,
        'Este boleto ya fue utilizado.',
      ),
      TicketStatus.reservado => (
        Icons.schedule,
        TosabusColors.naranja,
        'Tu código QR estará disponible cuando se confirme el pago.',
      ),
      _ => (
        Icons.qr_code_2,
        TosabusColors.grisMusgo,
        'El boleto todavía no tiene un código QR disponible.',
      ),
    };

    return Column(
      children: [
        Icon(icon, size: 72, color: color),
        const SizedBox(height: 16),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            color: TosabusColors.carbonVerdoso,
          ),
        ),
      ],
    );
  }
}

class _DetallesBoleto extends StatelessWidget {
  const _DetallesBoleto({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        leading: const Icon(
          Icons.info_outline,
          color: TosabusColors.azulCielo,
        ),
        title: const Text(
          'Detalles del boleto',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: TosabusColors.carbonVerdoso,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        children: [
          _FilaDetalle(label: 'Estado', value: ticket.status.label),
          if (ticket.createdAt != null)
            _FilaDetalle(
              label: 'Emitido',
              value: _formatearFecha(ticket.createdAt!),
            ),
          if (ticket.usedAt != null)
            _FilaDetalle(
              label: 'Usado',
              value: _formatearFecha(ticket.usedAt!),
            ),
          _FilaDetalle(label: 'Código', value: ticket.id),
        ],
      ),
    );
  }
}

class _FilaDetalle extends StatelessWidget {
  const _FilaDetalle({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: TosabusColors.grisMusgo,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: TosabusColors.carbonVerdoso,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatearFecha(DateTime fecha) {
  final local = fecha.toLocal();
  String dosDigitos(int valor) => valor.toString().padLeft(2, '0');
  return '${dosDigitos(local.day)}/${dosDigitos(local.month)}/${local.year} '
      '${dosDigitos(local.hour)}:${dosDigitos(local.minute)}';
}
