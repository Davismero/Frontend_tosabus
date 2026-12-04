/// Estados posibles de un boleto, alineados con el backend (T-17, RF-13).
enum TicketStatus {
  reservado('reservado', 'Pago pendiente'),
  pagado('pagado', 'Pagado'),
  emitido('emitido', 'Emitido'),
  usado('usado', 'Usado'),
  cancelado('cancelado', 'Cancelado'),
  expirado('expirado', 'Expirado'),
  desconocido('desconocido', 'Desconocido');

  const TicketStatus(this.value, this.label);

  /// Valor que usa el backend en el campo `estado`.
  final String value;

  /// Texto en español que se muestra al pasajero.
  final String label;

  static TicketStatus fromValue(String? value) {
    return TicketStatus.values.firstWhere(
      (estado) => estado.value == value,
      orElse: () => TicketStatus.desconocido,
    );
  }
}

/// Boleto digital del pasajero (T-17, T-18, T-19, RF-13, RF-14, RF-15).
///
/// El código QR solo existe cuando el backend emitió el boleto después del
/// pago; una reserva sin pagar todavía no tiene QR.
class Ticket {
  const Ticket({
    required this.id,
    required this.journeyId,
    required this.passengerId,
    required this.seatNumber,
    required this.status,
    this.qrCode,
    this.usedAt,
    this.createdAt,
    this.expiresAt,
  });

  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      id: json['id'] as String? ?? '',
      journeyId: json['viajeId'] as String? ?? '',
      passengerId: json['pasajeroId'] as String? ?? '',
      seatNumber: (json['numeroAsiento'] as num?)?.toInt() ?? 0,
      status: TicketStatus.fromValue(json['estado'] as String?),
      qrCode: json['codigoQR'] as String?,
      usedAt: _parseDate(json['fechaUso']),
      createdAt: _parseDate(json['creadoEn']),
      expiresAt: _parseDate(json['expiraEn']),
    );
  }

  final String id;
  final String journeyId;
  final String passengerId;
  final int seatNumber;
  final TicketStatus status;
  final String? qrCode;
  final DateTime? usedAt;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  /// Indica si el boleto ya tiene un código QR para mostrar.
  bool get hasQrCode => qrCode != null && qrCode!.trim().isNotEmpty;

  /// Un boleto solo permite abordar cuando está emitido y tiene QR (RF-13).
  bool get canBoard => status == TicketStatus.emitido && hasQrCode;

  /// Solo se pueden cancelar reservas o boletos que no han sido usados/cancelados/expirados (T-18, RF-14).
  bool get canCancel =>
      status == TicketStatus.reservado ||
      status == TicketStatus.pagado ||
      status == TicketStatus.emitido;

  /// Boletos próximos/activos en el historial (T-19, RF-15).
  bool get isUpcoming => canCancel;

  /// Boletos pasados o inactivos en el historial (T-19, RF-15).
  bool get isPast =>
      status == TicketStatus.usado ||
      status == TicketStatus.cancelado ||
      status == TicketStatus.expirado;

  static DateTime? _parseDate(Object? value) {
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
