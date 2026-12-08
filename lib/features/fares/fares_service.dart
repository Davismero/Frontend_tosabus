import 'package:tosabus_mobile/core/api/api_service.dart';

class FaresService {
  final ApiService api;
  FaresService({ApiService? api}) : api = api ?? ApiService();

  Future<List<dynamic>> list({required String rutaId}) async {
    return await api.getList(
      '/fares',
      queryParameters: {'rutaId': rutaId},
    );
  }

  Future<List<dynamic>> precioTramo({required String rutaId, required String origenId, required String destinoId, required String fecha}) async {
    final mapa = await api.getMap(
      '/fares/tramo',
      queryParameters: {
        'rutaId': rutaId,
        'origenId': origenId,
        'destinoId': destinoId,
        'fecha': fecha,
      },
    );
    return [mapa];
  }
}