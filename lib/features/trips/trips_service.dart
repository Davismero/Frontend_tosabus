import 'package:tosabus_mobile/core/api/api_service.dart';

/// Servicio para buscar viajes por origen, destino y fecha (T-14, RF-14).
class TripsService {
  final ApiService api;
  TripsService({ApiService? api}) : api = api ?? ApiService();

  /// Busca viajes disponibles filtrando por origen, destino y fecha.
  /// Devuelve una lista de viajes con sus horarios y tarifas asociadas.
  Future<List<dynamic>> search({
    required String origen,
    required String destino,
    required String fecha,
  }) async {
    final res = await api.getList(
      '/trips',
      headers: {
        'origen': origen,
        'destino': destino,
        'fecha': fecha,
      },
    );
    return res;
  }
}
