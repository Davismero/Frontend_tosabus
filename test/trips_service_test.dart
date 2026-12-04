import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/features/trips/trips_service.dart';

class MockHttpClient extends http.BaseClient {
  final List<dynamic> respuesta;
  Uri? ultimaUrl;
  Map<String, String>? ultimosHeaders;

  MockHttpClient(this.respuesta);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    ultimaUrl = request.url;
    ultimosHeaders = request.headers;
    final bytes = utf8.encode(jsonEncode(respuesta));
    return http.StreamedResponse(
      Stream.fromIterable([bytes]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  group('TripsService (T-14, RF-06)', () {
    test('busca viajes enviando origen, destino y fecha como query params', () async {
      final respuesta = [
        {
          'id': 'viaje-1',
          'rutaId': 'ruta-1',
          'fechaHoraSalida': '2026-12-10T08:00:00.000Z',
          'fechaHoraLlegada': '2026-12-10T10:00:00.000Z',
          'precio': 1.50,
          'moneda': 'USD',
          'estado': 'programado',
        },
      ];
      final mockClient = MockHttpClient(respuesta);
      final api = ApiService(client: mockClient);
      final service = TripsService(api: api);

      final lista = await service.search(
        origen: 'Tosagua',
        destino: 'Chone',
        fecha: '2026-12-10',
      );

      expect(lista, hasLength(1));
      expect(lista[0]['precio'], 1.50);
      expect(mockClient.ultimaUrl?.path, endsWith('/trips'));
      expect(mockClient.ultimaUrl?.queryParameters, {
        'origen': 'Tosagua',
        'destino': 'Chone',
        'fecha': '2026-12-10',
      });
    });
  });
}
