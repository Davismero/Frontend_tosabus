import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/tracking/tracking_service.dart';
import 'package:tosabus_mobile/features/trips/driver_trip_screen.dart';
import 'package:tosabus_mobile/features/trips/trips_service.dart';

class _DriverTripMockClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.path.endsWith('/tracking/ubicaciones')) {
      final body = jsonEncode({
        'id': 'ubi-1',
        'viajeId': 'viaje-1',
        'conductorId': 'cond-1',
        'latitud': -0.7856,
        'longitud': -80.2367,
        'consentimientoOtorgado': true,
        'registradoEn': '2026-12-04T01:00:00.000Z',
      });
      return http.StreamedResponse(
        Stream.fromIterable([utf8.encode(body)]),
        201,
        headers: {'content-type': 'application/json'},
      );
    }

    final esIniciar = request.url.path.endsWith('/iniciar');
    final body = jsonEncode({
      'id': 'viaje-1',
      'estado': esIniciar ? 'en_curso' : 'completado',
    });
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(body)]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  testWidgets('DriverTripScreen (T-22, T-23) inicia viaje, pide consentimiento y envía ubicación', (
    WidgetTester tester,
  ) async {
    final api = ApiService(client: _DriverTripMockClient());
    final tripsService = TripsService(api: api);
    final trackingService = TrackingService(api: api);

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: DriverTripScreen(
          tripId: 'viaje-1',
          driverId: 'cond-1',
          tripsService: tripsService,
          trackingService: trackingService,
        ),
      ),
    );

    expect(find.text('Programado'), findsOneWidget);
    expect(find.text('Envío de ubicación: Detenido'), findsOneWidget);

    await tester.tap(find.text('Iniciar viaje'));
    await tester.pumpAndSettle();

    expect(find.text('En curso'), findsOneWidget);
    // Sin consentimiento sigue detenido (RF-28)
    expect(find.text('Envío de ubicación: Detenido'), findsOneWidget);

    // Activar consentimiento
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Envío de ubicación: Activo'), findsOneWidget);

    await tester.tap(find.text('Enviar ubicación ahora'));
    await tester.pumpAndSettle();
    expect(find.text('Ubicación enviada correctamente'), findsOneWidget);

    await tester.tap(find.text('Finalizar viaje'));
    await tester.pumpAndSettle();
    expect(find.text('Completado'), findsOneWidget);
    expect(find.text('Envío de ubicación: Detenido'), findsOneWidget);
  });
}
