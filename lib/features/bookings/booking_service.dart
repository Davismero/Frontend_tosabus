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
}
