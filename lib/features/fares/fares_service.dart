import 'package:http/http.dart' as http;
import 'package:tosabus_mobile/core/api/api_service.dart';

class FaresService {
  final ApiService api;
  FaresService({ApiService? api}) : api = api ?? ApiService();

  Future<List<dynamic>> list({required String rutaId}) async {
    return await api.getList('/fares', headers: {'rutaId': rutaId});
  }

  Future<List<dynamic>> precioTramo({required String rutaId, required String origenId, required String destinoId, required String fecha}) async {
    return await api.getList('/fares/tramo', headers: {'rutaId': rutaId, 'origenId': origenId, 'destinoId': destinoId, 'fecha': fecha});
  }
}