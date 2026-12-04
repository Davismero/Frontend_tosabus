import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/routes/routes_service.dart';
import 'package:tosabus_mobile/features/tracking/bus_map_screen.dart';
import 'package:tosabus_mobile/features/tracking/tracking_service.dart';

class _MapMockHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.path.endsWith('/stops')) {
      final stops = jsonEncode([
        {
          'id': 'par-1',
          'nombre': 'Terminal Tosagua',
          'latitud': -0.7856,
          'longitud': -80.2367,
          'orden': 1,
        },
        {
          'id': 'par-2',
          'nombre': 'Parque Chone',
          'latitud': -0.6983,
          'longitud': -80.0936,
          'orden': 2,
        },
      ]);
      return http.StreamedResponse(
        Stream.fromIterable([utf8.encode(stops)]),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (request.url.path.endsWith('/eta')) {
      final paradaId = request.url.queryParameters['paradaId'];
      final esSegunda = paradaId == 'par-2';
      final eta = jsonEncode({
        'viajeId': 'viaje-1',
        'paradaId': paradaId ?? 'par-1',
        'nombreParada': esSegunda ? 'Parque Chone' : 'Terminal Tosagua',
        'distanciaKm': esSegunda ? 9.2 : 4.5,
        'minutosEstimados': esSegunda ? 12 : 6,
        'llegadaEstimada': '2026-12-04T01:06:00.000Z',
        'actualizadoEn': '2026-12-04T01:00:00.000Z',
      });
      return http.StreamedResponse(
        Stream.fromIterable([utf8.encode(eta)]),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    final loc = jsonEncode({
      'id': 'ubi-1',
      'viajeId': 'viaje-1',
      'conductorId': 'cond-1',
      'latitud': -0.7420,
      'longitud': -80.1650,
      'velocidadKmh': 52.0,
      'consentimientoOtorgado': true,
      'registradoEn': '2026-12-04T01:00:00.000Z',
    });
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(loc)]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  testWidgets('BusMapScreen (T-25, RF-25) muestra mapa, ruta, paradas y posición del bus', (
    WidgetTester tester,
  ) async {
    final api = ApiService(client: _MapMockHttpClient());
    final trackingService = TrackingService(api: api);
    final routesService = RoutesService(api: api);

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: BusMapScreen(
          tripId: 'viaje-1',
          routeId: 'ruta-1',
          trackingService: trackingService,
          routesService: routesService,
          enableLivePolling: false,
          showTileLayer: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bus en vivo (52 km/h)'), findsOneWidget);
    expect(find.text('Llegada a Terminal Tosagua: ~6 min (4.5 km)'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byIcon(Icons.location_on), findsNWidgets(2));
    expect(find.byIcon(Icons.directions_bus), findsOneWidget);

    // Cambiar parada en el selector y verificar actualización de ETA (T-26, RF-26).
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parque Chone').last);
    await tester.pumpAndSettle();

    expect(find.text('Llegada a Parque Chone: ~12 min (9.2 km)'), findsOneWidget);
  });
}
