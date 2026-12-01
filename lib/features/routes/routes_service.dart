import 'package:http/http.dart' as http;
import 'package:tosabus_mobile/core/api/api_service.dart';

class RoutesService {
  final ApiService api;
  RoutesService({ApiService? api}) : api = api ?? ApiService();

  Future<List<dynamic>> list() async {
    return await api.getList('/routes');
  }

  Future<List<dynamic>> stops(String rutaId) async {
    return await api.getList('/routes/$rutaId/stops');
  }
}