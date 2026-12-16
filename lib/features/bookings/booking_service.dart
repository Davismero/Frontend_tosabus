import 'dart:convert';

import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';

/// Excepción tipada al validar un código QR (T-20, RF-16).
class QrValidationException implements Exception {
  const QrValidationException({
    required this.isAlreadyUsed,
    required this.message,
  });

  final bool isAlreadyUsed;
  final String message;

  @override
  String toString() => message;
}

/// Servicio para gestionar reservas de asientos (T-15, T-17, T-18, T-19, T-20).
class BookingService {
  final ApiService api;
  BookingService({ApiService? api}) : api = api ?? ApiService();

  /// Reserva un asiento (manual o automático) o un cupo de pie en un viaje.
  /// Lanza excepción si no hay disponibilidad (RF-11: sin duplicados).
  Future<Ticket> reserveSeat({
    required String journeyId,
    required String passengerId,
    int? seatNumber,
    String tipoUbicacion = 'asiento',
    bool asignacionAutomatica = false,
    String? paradaOrigenId,
    String? paradaDestinoId,
    String categoriaTarifa = 'general',
  }) async {
    final payload = <String, dynamic>{
      'viajeId': journeyId,
      'pasajeroId': passengerId,
      'tipoUbicacion': tipoUbicacion,
      'asignacionAutomatica': asignacionAutomatica,
      'categoriaTarifa': categoriaTarifa,
    };
    if (seatNumber != null) {
      payload['numeroAsiento'] = seatNumber;
    }
    if (paradaOrigenId != null && paradaOrigenId.isNotEmpty) {
      payload['paradaOrigenId'] = paradaOrigenId;
    }
    if (paradaDestinoId != null && paradaDestinoId.isNotEmpty) {
      payload['paradaDestinoId'] = paradaDestinoId;
    }
    final res = await api.post('/bookings', payload);
    final data = jsonDecode(res) as Map<String, dynamic>;
    return Ticket.fromJson(data);
  }

  /// Convierte una reserva en voucher QR para pagar en efectivo al conductor.
  Future<Ticket> requestCashVoucher(String bookingId) async {
    final res = await api.post('/bookings/$bookingId/solicitar-efectivo', null);
    final data = jsonDecode(res) as Map<String, dynamic>;
    return Ticket.fromJson(data);
  }

  /// Cancela una reserva activa y libera el asiento (T-18, RF-14).
  Future<Ticket> cancelBooking(String bookingId) async {
    final res = await api.post('/bookings/$bookingId/cancelar', null);
    final data = jsonDecode(res) as Map<String, dynamic>;
    return Ticket.fromJson(data);
  }

  /// Elimina del historial un boleto ya cancelado, usado o expirado.
  Future<void> deleteTicket(String bookingId) async {
    await api.delete('/bookings/$bookingId');
  }

  /// Lista el historial de boletos filtrando opcionalmente por pasajero, viaje o estado (T-19, RF-15).
  Future<List<Ticket>> listTickets({
    String? passengerId,
    String? journeyId,
    String? status,
  }) async {
    final params = <String, String>{};
    if (passengerId != null && passengerId.isNotEmpty) {
      params['pasajeroId'] = passengerId;
    }
    if (journeyId != null && journeyId.isNotEmpty) {
      params['viajeId'] = journeyId;
    }
    if (status != null && status.isNotEmpty) {
      params['estado'] = status;
    }

    final lista = await api.getList(
      '/bookings',
      queryParameters: params.isEmpty ? null : params,
    );
    return lista
        .whereType<Map<String, dynamic>>()
        .map(Ticket.fromJson)
        .toList();
  }

  /// Valida el código QR de un boleto por el conductor (T-20, RF-16).
  Future<Ticket> validateQr({
    required String qrCode,
    required String driverId,
    required String journeyId,
    bool approveCash = false,
  }) async {
    try {
      final res = await api.post('/bookings/validar-qr', {
        'codigoQR': qrCode.trim(),
        'conductorId': driverId,
        'viajeId': journeyId.trim(),
        if (approveCash) 'aprobarEfectivo': true,
      });
      final data = jsonDecode(res) as Map<String, dynamic>;
      return Ticket.fromJson(data);
    } catch (e) {
      final texto = e.toString();
      final yaUsado =
          texto.contains('409') || texto.toLowerCase().contains('usado');
      throw QrValidationException(
        isAlreadyUsed: yaUsado,
        message: yaUsado
            ? 'Este boleto ya fue usado anteriormente.'
            : 'Código QR inválido o no corresponde a este viaje.',
      );
    }
  }
}
