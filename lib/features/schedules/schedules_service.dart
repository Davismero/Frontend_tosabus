import 'package:tosabus_mobile/core/api/api_service.dart';

class SchedulesService {
  final ApiService api;
  SchedulesService({ApiService? api}) : api = api ?? ApiService();

  Future<List<dynamic>> list({required String rutaId, required String fecha}) async {
    return await api.getList(
      '/schedules',
      queryParameters: {'rutaId': rutaId, 'fecha': fecha},
    );
  }

  Future<List<dynamic>> fares({required String rutaId}) async {
    return await api.getList(
      '/fares',
      queryParameters: {'rutaId': rutaId},
    );
  }

  Future<List<dynamic>> tramo({required String rutaId, required String origenId, required String destinoId, required String fecha}) async {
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