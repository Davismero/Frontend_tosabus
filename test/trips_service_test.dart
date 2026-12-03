import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/features/trips/trips_service.dart';

class MockHttpClient extends http.BaseClient {
  final List<dynamic> respuesta;
  MockHttpClient(this.respuesta);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final bytes = utf8.encode(jsonEncode(respuesta));
    return http.StreamedResponse(
      Stream.fromIterable([bytes]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  group('TripsService (T-14, RF-14)', () {
    test('busca viajes por origen, destino y fecha', () async {
      final respuesta = [
        {
          'id': 'viaje-1',
          'ruta': {'nombre': 'Ruta Tosagua - Chone'},
          'horario': {'hora_salida': '08:00', 'hora_llegada': '10:00'},
          'precio': 1.50,
          'moneda': 'USD',
        },
      ];
      final api = ApiService(client: MockHttpClient(respuesta));
      final service = TripsService(api: api);

      final lista = await service.search(
        origen: 'Tosagua',
        destino: 'Chone',
        fecha: '2026-12-10',
      );

      expect(lista, hasLength(1));
      expect(lista[0]['precio'], 1.50);
    });
  });
}
