import 'dart:convert';

import 'package:tosabus_mobile/core/api/api_service.dart';

/// Servicio para buscar y operar viajes (T-14, T-22, RF-06, RF-23).
class TripsService {
  final ApiService api;
  TripsService({ApiService? api}) : api = api ?? ApiService();

  /// Busca viajes disponibles filtrando por origen, destino y fecha.
  Future<List<dynamic>> search({
    required String origen,
    required String destino,
    required String fecha,
  }) async {
    return api.getList(
      '/trips',
      queryParameters: {
        'origen': origen,
        'destino': destino,
        'fecha': fecha,
      },
    );
  }

  /// Inicia un viaje programado (T-22, RF-23).
  Future<Map<String, dynamic>> startTrip(String tripId) async {
    final res = await api.post('/trips/$tripId/iniciar', null);
    return jsonDecode(res) as Map<String, dynamic>;
  }

  /// Finaliza un viaje en curso (T-22, RF-23).
  Future<Map<String, dynamic>> finishTrip(String tripId) async {
    final res = await api.post('/trips/$tripId/finalizar', null);
    return jsonDecode(res) as Map<String, dynamic>;
  }

  /// Reinicia un viaje completado para volver a realizar el recorrido.
  Future<Map<String, dynamic>> restartTrip(String tripId) async {
    final res = await api.post('/trips/$tripId/reiniciar', null);
    return jsonDecode(res) as Map<String, dynamic>;
  }
}
