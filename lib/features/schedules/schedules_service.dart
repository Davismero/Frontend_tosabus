import 'package:http/http.dart' as http;
import 'package:tosabus_mobile/core/api/api_service.dart';

class SchedulesService {
  final ApiService api;
  SchedulesService({ApiService? api}) : api = api ?? ApiService();

  Future<List<dynamic>> list({required String rutaId, required String fecha}) async {
    return await api.getList('/schedules', headers: {'rutaId': rutaId, 'fecha': fecha});
  }

  Future<List<dynamic>> fares({required String rutaId}) async {
    return await api.getList('/fares', headers: {'rutaId': rutaId});
  }

  Future<List<dynamic>> tramo({required String rutaId, required String origenId, required String destinoId, required String fecha}) async {
    return await api.getList('/fares/tramo', headers: {'rutaId': rutaId, 'origenId': origenId, 'destinoId': destinoId, 'fecha': fecha});
  }
}