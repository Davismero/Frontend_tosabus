import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/theme/tosabus_colors.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';
import 'package:tosabus_mobile/features/bookings/ticket_screen.dart';
import 'package:tosabus_mobile/features/payments/payment_screen.dart';

/// Pantalla de reserva de asiento con bloqueo y sin duplicados
/// (T-15, T-17, T-21, RF-10, RF-11, RF-13).
class BookingScreen extends StatefulWidget {
  final String journeyId;
  final String passengerId;
  final int totalSeats;
  final BookingService? bookingService;

  const BookingScreen({
    super.key,
    required this.journeyId,
    required this.passengerId,
    this.totalSeats = 40,
    this.bookingService,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late final BookingService _service;

  int? _selectedSeat;
  Set<int> _occupiedSeats = <int>{};
  int _standingCount = 0;
  bool _loadingSeats = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _service = widget.bookingService ?? BookingService();
    _loadOccupiedSeats();
  }

  /// Carga los asientos ocupados desde los boletos activos del viaje (T-21, RF-10).
  Future<void> _loadOccupiedSeats() async {
    setState(() => _loadingSeats = true);
    try {
      final boletos = await _service.listTickets(journeyId: widget.journeyId);
      final activos = boletos.where((b) => b.isUpcoming).toList();
      final ocupados = activos
          .where((b) => !b.isStanding && b.seatNumber > 0)
          .map((b) => b.seatNumber)
          .toSet();
      final dePie = activos.where((b) => b.isStanding).length;
      if (!mounted) return;
      setState(() {
        _occupiedSeats = ocupados;
        _standingCount = dePie;
        _loadingSeats = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSeats = false);
    }
  }

  bool _isSeatOccupied(int seat) => _occupiedSeats.contains(seat);

  bool _isSeatSelected(int seat) => _selectedSeat == seat;

  Future<void> _reserveSeat(int seatNumber, {bool irAPagar = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final ticket = await _service.reserveSeat(
        journeyId: widget.journeyId,
        passengerId: widget.passengerId,
        seatNumber: seatNumber,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _occupiedSeats = {..._occupiedSeats, seatNumber};
        _selectedSeat = null;
        _isLoading = false;
      });

      if (irAPagar) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PaymentScreen(ticket: ticket),
          ),
        );
        await _loadOccupiedSeats();
        return;
      }

      await _mostrarConfirmacion(ticket);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'No se pudo reservar el asiento. Puede que ya esté ocupado.';
      });
      await _loadOccupiedSeats();
    }
  }

  Future<void> _reserveStanding({required bool irAPagar}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final ticket = await _service.reserveSeat(
        journeyId: widget.journeyId,
        passengerId: widget.passengerId,
        tipoUbicacion: 'de_pie',
      );
      if (!mounted) return;
      setState(() {
        _standingCount += 1;
        _selectedSeat = null;
        _isLoading = false;
      });
      if (irAPagar) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PaymentScreen(ticket: ticket),
          ),
        );
        await _loadOccupiedSeats();
        return;
      }
      await _mostrarConfirmacion(ticket);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'No hay cupo disponible para pasajeros de pie en este viaje.';
      });
      await _loadOccupiedSeats();
    }
  }

  /// Confirma la reserva y ofrece abrir el boleto digital (T-17, T-21, RF-13).
  Future<void> _mostrarConfirmacion(Ticket ticket) async {
    final verBoleto = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: TosabusColors.verdeExito,
          size: 40,
        ),
        title: const Text('Asiento reservado'),
        content: Text(
          ticket.hasQrCode
              ? 'El asiento ${ticket.seatNumber} quedó reservado. Tu boleto ya está listo.'
              : 'El asiento ${ticket.seatNumber} quedó reservado. El código QR se habilitará cuando se confirme el pago.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cerrar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ver boleto'),
          ),
        ],
      ),
    );

    if (verBoleto != true || !mounted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TicketScreen(
          ticket: ticket,
          bookingService: _service,
        ),
      ),
    );
    await _loadOccupiedSeats();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservar Asiento'),
        backgroundColor: TosabusColors.verdeTosaBus,
        foregroundColor: TosabusColors.blanco,
        actions: [
          IconButton(
            onPressed: _loadingSeats ? null : _loadOccupiedSeats,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar disponibilidad',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selecciona tu asiento',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: TosabusColors.carbonVerdoso,
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _LeyendaAsiento(
                      label: 'Libre',
                      color: TosabusColors.blanco,
                      borderColor: TosabusColors.grisBorde,
                    ),
                    _LeyendaAsiento(
                      label: 'Seleccionado',
                      color: TosabusColors.dorado,
                      borderColor: TosabusColors.verdeBosque,
                    ),
                    _LeyendaAsiento(
                      label: 'Ocupado',
                      color: TosabusColors.rojo,
                      borderColor: TosabusColors.rojo,
                      icon: Icons.lock,
                    ),
                  ],
                ),
                if (_occupiedSeats.length >= widget.totalSeats) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () => _reserveStanding(irAPagar: true),
                      icon: const Icon(Icons.directions_walk),
                      label: Text(
                        'Bus lleno · Viajar de pie (actuales: $_standingCount)',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TosabusColors.dorado,
                        foregroundColor: TosabusColors.carbonVerdoso,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  color: TosabusColors.rojo,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: _loadingSeats
                ? const Center(child: CircularProgressIndicator())
                : GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      childAspectRatio: 0.7,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: widget.totalSeats,
                    itemBuilder: (context, index) {
                      final seatNumber = index + 1;
                      final isOccupied = _isSeatOccupied(seatNumber);
                      final isSelected = _isSeatSelected(seatNumber);

                      return GestureDetector(
                        onTap: isOccupied
                            ? null
                            : () {
                                setState(() {
                                  _selectedSeat = seatNumber;
                                  _errorMessage = null;
                                });
                              },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isOccupied
                                ? TosabusColors.rojo
                                : isSelected
                                    ? TosabusColors.dorado
                                    : TosabusColors.blanco,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? TosabusColors.verdeBosque
                                  : TosabusColors.grisBorde,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$seatNumber',
                                style: TextStyle(
                                  color: isOccupied
                                      ? TosabusColors.blanco
                                      : TosabusColors.carbonVerdoso,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (isOccupied)
                                const Icon(
                                  Icons.lock,
                                  size: 16,
                                  color: TosabusColors.blanco,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: (_selectedSeat == null || _isLoading)
                        ? null
                        : () => _reserveSeat(_selectedSeat!, irAPagar: false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TosabusColors.dorado,
                      foregroundColor: TosabusColors.carbonVerdoso,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: TosabusColors.carbonVerdoso,
                            ),
                          )
                        : const Text('Reservar Asiento'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: (_selectedSeat == null || _isLoading)
                        ? null
                        : () => _reserveSeat(_selectedSeat!, irAPagar: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TosabusColors.verdeTosaBus,
                      foregroundColor: TosabusColors.blanco,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Comprar Asiento'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LeyendaAsiento extends StatelessWidget {
  const _LeyendaAsiento({
    required this.label,
    required this.color,
    required this.borderColor,
    this.icon,
  });

  final String label;
  final Color color;
  final Color borderColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: icon != null
              ? Icon(icon, size: 12, color: TosabusColors.blanco)
              : null,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: TosabusColors.grisMusgo,
          ),
        ),
      ],
    );
  }
}
