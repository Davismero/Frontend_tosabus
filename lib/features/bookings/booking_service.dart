import 'dart:convert';

import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';

/// Servicio para gestionar reservas de asientos (T-15, T-17, T-18, RF-11, RF-13, RF-14).
class BookingService {
  final ApiService api;
  BookingService({ApiService? api}) : api = api ?? ApiService();

  /// Reserva un asiento en un viaje y devuelve el boleto creado.
  /// Lanza excepción si el asiento ya está ocupado (RF-11: sin duplicados).
  Future<Ticket> reserveSeat({
    required String journeyId,
    required String passengerId,
    required int seatNumber,
  }) async {
    final res = await api.post('/bookings', {
      'viajeId': journeyId,
      'pasajeroId': passengerId,
      'numeroAsiento': seatNumber,
    });
    final data = jsonDecode(res) as Map<String, dynamic>;
    return Ticket.fromJson(data);
  }

  /// Cancela una reserva activa y libera el asiento (T-18, RF-14).
  Future<Ticket> cancelBooking(String bookingId) async {
    final res = await api.post('/bookings/$bookingId/cancelar', null);
    final data = jsonDecode(res) as Map<String, dynamic>;
    return Ticket.fromJson(data);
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
}
