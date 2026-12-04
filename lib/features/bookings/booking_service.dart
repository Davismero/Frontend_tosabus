import 'dart:convert';

import 'package:tosabus_mobile/core/api/api_service.dart';

/// Servicio para gestionar reservas de asientos (T-15, RF-11).
class BookingService {
  final ApiService api;
  BookingService({ApiService? api}) : api = api ?? ApiService();

  /// Reserva un asiento en un viaje.
  /// Lanza excepción si el asiento ya está ocupado (RF-11: sin duplicados).
  Future<Map<String, dynamic>> reserveSeat({
    required String journeyId,
    required String passengerId,
    required int seatNumber,
  }) async {
    final res = await api.post(
      '/bookings',
      {
        'viajeId': journeyId,
        'pasajeroId': passengerId,
        'numeroAsiento': seatNumber,
      },
    );
    final data = jsonDecode(res) as Map<String, dynamic>;
    return {
      'id': data['id'],
      'journeyId': data['viajeId'],
      'passengerId': data['pasajeroId'],
      'seatNumber': data['numeroAsiento'],
      'status': data['estado'],
      'qrCode': data['codigoQR'],
      'createdAt': data['creadoEn'],
    };
  }
}
