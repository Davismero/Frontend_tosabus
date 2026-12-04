import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';
import 'package:tosabus_mobile/features/payments/payments_service.dart';

/// Pantalla de pago del boleto en modo de pruebas (T-33, RF-17 a RF-20, RF-22).
///
/// Delega el cobro al puerto de pasarela del backend; nunca solicita datos de tarjeta.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.ticket,
    this.amount = 2.50,
    this.paymentsService,
  });

  final Ticket ticket;
  final double amount;
  final PaymentsService? paymentsService;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final PaymentsService _paymentsService;
  bool _procesando = false;
  int _intento = 0;
  Map<String, dynamic>? _comprobante;
  String? _codigoQR;
  String? _motivoRechazo;
  bool _puedeReintentar = true;

  @override
  void initState() {
    super.initState();
    _paymentsService = widget.paymentsService ?? PaymentsService();
  }

  String _nuevaClaveIdempotencia() {
    _intento += 1;
    return 'app-${widget.ticket.id}-$_intento';
  }

  Future<void> _pagarEnPasarela({required bool simularRechazo}) async {
    setState(() {
      _procesando = true;
      _motivoRechazo = null;
    });

    try {
      final inicio = await _paymentsService.initiatePayment(
        ticketId: widget.ticket.id,
        amount: widget.amount,
        idempotencyKey: _nuevaClaveIdempotencia(),
      );
      final pagoId = inicio['id']?.toString() ?? '';

      if (simularRechazo) {
        final rechazo = await _paymentsService.rejectPayment(
          paymentId: pagoId,
          reason: 'Fondos insuficientes (simulación de pruebas)',
        );
        if (!mounted) return;
        setState(() {
          _procesando = false;
          _motivoRechazo =
              rechazo['motivo']?.toString() ?? 'Pago rechazado por la pasarela';
          _puedeReintentar = rechazo['puedeReintentar'] as bool? ?? true;
        });
        return;
      }

      final confirmado = await _paymentsService.confirmPayment(
        paymentId: pagoId,
      );
      final comprobante = await _paymentsService.getReceipt(pagoId);

      if (!mounted) return;
      setState(() {
        _procesando = false;
        _comprobante = comprobante;
        _codigoQR = confirmado['codigoQR']?.toString() ??
            comprobante['codigoQR']?.toString();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _procesando = false;
        _motivoRechazo =
            'No se pudo completar el pago. Verifica tu conexión o si la reserva sigue vigente.';
        _puedeReintentar = true;
      });
    }
  }

  Ticket _boletoActualizado() {
    return Ticket(
      id: widget.ticket.id,
      journeyId: widget.ticket.journeyId,
      passengerId: widget.ticket.passengerId,
      seatNumber: widget.ticket.seatNumber,
      status: TicketStatus.emitido,
      qrCode: _codigoQR,
      usedAt: widget.ticket.usedAt,
      createdAt: widget.ticket.createdAt,
      expiresAt: widget.ticket.expiresAt,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pagado = _comprobante != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pago del boleto'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resumen de reserva',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: TosabusColors.carbonVerdoso,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Asiento #${widget.ticket.seatNumber}',
                      style: const TextStyle(
                        fontSize: 15,
                        color: TosabusColors.carbonVerdoso,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total a pagar: \$${widget.amount.toStringAsFixed(2)} USD',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: TosabusColors.verdeTosaBus,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: TosabusColors.azulCielo,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Pasarela en modo de pruebas. TosaBus no solicita ni almacena datos de tarjeta.',
                            style: TextStyle(
                              fontSize: 12,
                              color: TosabusColors.grisMusgo,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (pagado) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: TosabusColors.blanco,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: TosabusColors.verdeExito, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: TosabusColors.verdeExito,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Pago aprobado',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: TosabusColors.verdeExito,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Comprobante: ${_comprobante!['numeroComprobante'] ?? '-'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: TosabusColors.carbonVerdoso,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Referencia: ${_comprobante!['referenciaExterna'] ?? '-'}',
                      style: const TextStyle(color: TosabusColors.grisMusgo),
                    ),
                    if (_codigoQR != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Boleto QR: $_codigoQR',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: TosabusColors.carbonVerdoso,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () =>
                    Navigator.of(context).pop(_boletoActualizado()),
                icon: const Icon(Icons.qr_code_2),
                label: const Text('Ver boleto con QR'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: TosabusColors.verdeTosaBus,
                  foregroundColor: TosabusColors.blanco,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ] else ...[
              if (_motivoRechazo != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: TosabusColors.blanco,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: TosabusColors.rojo, width: 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, color: TosabusColors.rojo),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _motivoRechazo!,
                          style: const TextStyle(
                            color: TosabusColors.rojo,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_puedeReintentar)
                ElevatedButton.icon(
                  onPressed: _procesando
                      ? null
                      : () => _pagarEnPasarela(simularRechazo: false),
                  icon: _procesando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: TosabusColors.blanco,
                          ),
                        )
                      : const Icon(Icons.payment),
                  label: Text(
                    _procesando
                        ? 'Procesando pago...'
                        : _motivoRechazo != null
                            ? 'Reintentar pago'
                            : 'Pagar con pasarela (Pruebas)',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TosabusColors.verdeTosaBus,
                    foregroundColor: TosabusColors.blanco,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _procesando
                    ? null
                    : () => _pagarEnPasarela(simularRechazo: true),
                icon: const Icon(Icons.report_problem_outlined),
                label: const Text('Simular rechazo de pasarela'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: TosabusColors.naranja,
                  side: const BorderSide(color: TosabusColors.naranja),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
