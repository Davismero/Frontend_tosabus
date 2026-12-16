import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';

enum _QrResultadoTipo { valido, efectivoPendiente, usado, invalido }

/// Pantalla de validación de boletos QR para el conductor (T-20, RF-16).
class ValidateQrScreen extends StatefulWidget {
  const ValidateQrScreen({
    super.key,
    required this.driverId,
    this.initialJourneyId = '',
    this.bookingService,
    this.showAppBar = true,
  });

  final String driverId;
  final String initialJourneyId;
  final BookingService? bookingService;
  final bool showAppBar;

  @override
  State<ValidateQrScreen> createState() => _ValidateQrScreenState();
}

class _ValidateQrScreenState extends State<ValidateQrScreen> {
  late final BookingService _service;
  late final TextEditingController _qrController;
  late final TextEditingController _viajeController;

  bool _validando = false;
  _QrResultadoTipo? _tipoResultado;
  String? _mensajeResultado;
  Ticket? _boletoValidado;
  String? _ultimoAutoQr;

  @override
  void initState() {
    super.initState();
    _service = widget.bookingService ?? BookingService();
    _qrController = TextEditingController();
    _viajeController = TextEditingController(text: widget.initialJourneyId);
  }

  @override
  void dispose() {
    _qrController.dispose();
    _viajeController.dispose();
    super.dispose();
  }

  static final RegExp _patronQr = RegExp(r'^TSB-[A-Za-z0-9]{8}-[A-Za-z0-9]{8}$');

  void _alCambiarQr(String valor) {
    final limpio = valor.trim();
    if (!_validando &&
        _ultimoAutoQr != limpio &&
        _patronQr.hasMatch(limpio)) {
      _ultimoAutoQr = limpio;
      _validar();
    }
  }

  Future<void> _validar() async {
    final qr = _qrController.text.trim();
    final viajeId = _viajeController.text.trim();

    if (qr.isEmpty || viajeId.isEmpty) {
      setState(() {
        _tipoResultado = _QrResultadoTipo.invalido;
        _mensajeResultado = 'Ingresa el código QR y el ID del viaje.';
        _boletoValidado = null;
      });
      return;
    }

    setState(() {
      _validando = true;
      _tipoResultado = null;
      _mensajeResultado = null;
      _boletoValidado = null;
    });

    try {
      final ticket = await _service.validateQr(
        qrCode: qr,
        driverId: widget.driverId,
        journeyId: viajeId,
      );
      if (!mounted) return;
      if (ticket.status == TicketStatus.pendienteEfectivo) {
        setState(() {
          _validando = false;
          _tipoResultado = _QrResultadoTipo.efectivoPendiente;
          _mensajeResultado =
              'Voucher en efectivo (${ticket.locationLabel}). Cobra al pasajero antes de aprobar el abordaje.';
          _boletoValidado = ticket;
        });
        return;
      }
      setState(() {
        _validando = false;
        _tipoResultado = _QrResultadoTipo.valido;
        _mensajeResultado =
            'Boleto válido. ${ticket.locationLabel} habilitado para abordar.';
        _boletoValidado = ticket;
      });
    } on QrValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _validando = false;
        _tipoResultado = e.isAlreadyUsed
            ? _QrResultadoTipo.usado
            : _QrResultadoTipo.invalido;
        _mensajeResultado = e.message;
        _boletoValidado = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _validando = false;
        _tipoResultado = _QrResultadoTipo.invalido;
        _mensajeResultado = 'Código QR inválido.';
        _boletoValidado = null;
      });
    }
  }

  Future<void> _aprobarEfectivo() async {
    final qr = _qrController.text.trim();
    final viajeId = _viajeController.text.trim();
    if (qr.isEmpty || viajeId.isEmpty) return;

    setState(() => _validando = true);
    try {
      final ticket = await _service.validateQr(
        qrCode: qr,
        driverId: widget.driverId,
        journeyId: viajeId,
        approveCash: true,
      );
      if (!mounted) return;
      setState(() {
        _validando = false;
        _tipoResultado = _QrResultadoTipo.valido;
        _mensajeResultado =
            'Cobro en efectivo aprobado. ${ticket.locationLabel} habilitado para abordar.';
        _boletoValidado = ticket;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _validando = false;
        _tipoResultado = _QrResultadoTipo.invalido;
        _mensajeResultado = 'No se pudo aprobar el cobro en efectivo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.showAppBar ? null : Colors.transparent,
      appBar: widget.showAppBar ? AppBar(title: const Text('Validar boleto QR')) : null,
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, widget.showAppBar ? 16 : 68, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Control de abordaje',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: TosabusColors.carbonVerdoso,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'El pasajero acerca su teléfono con el código QR al lector del bus; se valida automáticamente al detectarlo.',
              style: TextStyle(color: TosabusColors.grisMusgo),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _qrController,
              autofocus: true,
              onChanged: _alCambiarQr,
              onSubmitted: (_) => _validar(),
              decoration: const InputDecoration(
                labelText: 'Código QR (escaneo automático)',
                hintText: 'TSB-ABCD1234-EFGH5678',
                prefixIcon: Icon(Icons.qr_code_scanner),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _viajeController,
              decoration: const InputDecoration(
                labelText: 'ID del viaje',
                hintText: 'UUID del viaje en curso',
                prefixIcon: Icon(Icons.directions_bus),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _validando ? null : _validar,
              icon: _validando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.verified_user),
              label: Text(_validando ? 'Validando...' : 'Validar boleto'),
            ),
            if (_tipoResultado != null) ...[
              const SizedBox(height: 24),
              _TarjetaResultadoQr(
                tipo: _tipoResultado!,
                mensaje: _mensajeResultado ?? '',
                ticket: _boletoValidado,
                onAprobarEfectivo:
                    _tipoResultado == _QrResultadoTipo.efectivoPendiente &&
                            !_validando
                        ? _aprobarEfectivo
                        : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TarjetaResultadoQr extends StatelessWidget {
  const _TarjetaResultadoQr({
    required this.tipo,
    required this.mensaje,
    this.ticket,
    this.onAprobarEfectivo,
  });

  final _QrResultadoTipo tipo;
  final String mensaje;
  final Ticket? ticket;
  final VoidCallback? onAprobarEfectivo;

  @override
  Widget build(BuildContext context) {
    final (titulo, color, icon) = switch (tipo) {
      _QrResultadoTipo.valido => (
        'Boleto válido',
        TosabusColors.verdeExito,
        Icons.check_circle,
      ),
      _QrResultadoTipo.efectivoPendiente => (
        'Cobro en efectivo pendiente',
        TosabusColors.naranja,
        Icons.payments_outlined,
      ),
      _QrResultadoTipo.usado => (
        'Boleto usado',
        TosabusColors.naranja,
        Icons.history,
      ),
      _QrResultadoTipo.invalido => (
        'Boleto inválido',
        TosabusColors.rojo,
        Icons.cancel,
      ),
    };

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(height: 12),
            Text(
              titulo,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(color: TosabusColors.carbonVerdoso),
            ),
            if (ticket != null) ...[
              const SizedBox(height: 8),
              Text(
                'Boleto: ${ticket!.id}',
                style: const TextStyle(
                  fontSize: 12,
                  color: TosabusColors.grisMusgo,
                ),
              ),
            ],
            if (onAprobarEfectivo != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onAprobarEfectivo,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Confirmar cobro en efectivo y abordar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TosabusColors.verdeExito,
                    foregroundColor: TosabusColors.blanco,
                    padding: const EdgeInsets.symmetric(vertical: 14),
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
