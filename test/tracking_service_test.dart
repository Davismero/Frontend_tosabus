import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/features/tracking/tracking_service.dart';

class _TrackingMockHttpClient extends http.BaseClient {
  Uri? ultimaUrl;
  String? ultimoBody;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    ultimaUrl = request.url;
    if (request is http.Request) {
      ultimoBody = request.body;
    }
    final payload = jsonEncode({
      'id': 'ubi-1',
      'viajeId': 'viaje-1',
      'conductorId': 'cond-1',
      'latitud': -0.7856,
      'longitud': -80.2367,
      'consentimientoOtorgado': true,
      'registradoEn': '2026-12-04T01:00:00.000Z',
    });
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(payload)]),
      201,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  group('TrackingService (T-23, RF-24, RF-28)', () {
    test('envía ubicación cuando el conductor otorga consentimiento', () async {
      final client = _TrackingMockHttpClient();
      final service = TrackingService(api: ApiService(client: client));

      final res = await service.sendLocation(
        tripId: 'viaje-1',
        driverId: 'cond-1',
        latitude: -0.7856,
        longitude: -80.2367,
        consentGranted: true,
      );

      expect(client.ultimaUrl?.path, endsWith('/tracking/ubicaciones'));
      expect(res['consentimientoOtorgado'], isTrue);
    });

    test('rechaza enviar ubicación sin consentimiento (RF-28)', () async {
      final client = _TrackingMockHttpClient();
      final service = TrackingService(api: ApiService(client: client));

      expect(
        () => service.sendLocation(
          tripId: 'viaje-1',
          driverId: 'cond-1',
          latitude: -0.7856,
          longitude: -80.2367,
          consentGranted: false,
        ),
        throwsStateError,
      );
    });
    test('consulta ETA del viaje para una parada (T-26, RF-26)', () async {
      final client = _TrackingMockHttpClient();
      final service = TrackingService(api: ApiService(client: client));

      await service.getEta(tripId: 'viaje-1', stopId: 'parada-1');

      expect(client.ultimaUrl?.path, endsWith('/tracking/viajes/viaje-1/eta'));
      expect(client.ultimaUrl?.queryParameters['paradaId'], 'parada-1');
    });
  });
}
