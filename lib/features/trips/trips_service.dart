import 'package:tosabus_mobile/core/api/api_service.dart';

/// Servicio para buscar viajes por origen, destino y fecha (T-14, RF-06).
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
}
