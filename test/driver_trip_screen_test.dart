import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/trips/driver_trip_screen.dart';
import 'package:tosabus_mobile/features/trips/trips_service.dart';

class _DriverTripMockClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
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
  testWidgets('DriverTripScreen (T-22, RF-23) inicia y finaliza el viaje', (
    WidgetTester tester,
  ) async {
    final service = TripsService(api: ApiService(client: _DriverTripMockClient()));

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: DriverTripScreen(
          tripId: 'viaje-1',
          tripsService: service,
        ),
      ),
    );

    expect(find.text('Programado'), findsOneWidget);
    expect(find.text('Envío de ubicación: Detenido'), findsOneWidget);

    await tester.tap(find.text('Iniciar viaje'));
    await tester.pumpAndSettle();

    expect(find.text('En curso'), findsOneWidget);
    expect(find.text('Envío de ubicación: Activo'), findsOneWidget);

    await tester.tap(find.text('Finalizar viaje'));
    await tester.pumpAndSettle();

    expect(find.text('Completado'), findsOneWidget);
    expect(find.text('Envío de ubicación: Detenido'), findsOneWidget);
  });
}
