import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/bookings/booking_screen.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';

class _BookingMockHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method == 'GET') {
      final listPayload = jsonEncode([
        {
          'id': 'bol-1',
          'viajeId': 'viaje-1',
          'pasajeroId': 'otro',
          'numeroAsiento': 2,
          'estado': 'emitido',
          'creadoEn': '2026-12-03T10:00:00.000Z',
        },
        {
          'id': 'bol-canc',
          'viajeId': 'viaje-1',
          'pasajeroId': 'otro',
          'numeroAsiento': 3,
          'estado': 'cancelado',
          'creadoEn': '2026-12-03T10:00:00.000Z',
        },
      ]);
      return http.StreamedResponse(
        Stream.fromIterable([utf8.encode(listPayload)]),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    final postPayload = jsonEncode({
      'id': 'bol-nuevo',
      'viajeId': 'viaje-1',
      'pasajeroId': 'pas-1',
      'numeroAsiento': 4,
      'estado': 'reservado',
      'creadoEn': '2026-12-03T11:00:00.000Z',
    });
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(postPayload)]),
      201,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  testWidgets('BookingScreen (T-21, RF-10) carga asientos ocupados reales y reserva libre', (
    WidgetTester tester,
  ) async {
    final service = BookingService(api: ApiService(client: _BookingMockHttpClient()));

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: BookingScreen(
          journeyId: 'viaje-1',
          passengerId: 'pas-1',
          totalSeats: 6,
          bookingService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Asiento 2 está ocupado (icono de candado); asiento 3 fue cancelado y está libre.
    expect(find.byIcon(Icons.lock), findsNWidgets(2)); // 1 en leyenda + 1 en asiento 2

    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reservar Asiento'));
    await tester.pumpAndSettle();

    expect(find.text('Asiento reservado'), findsOneWidget);
    expect(find.text('Ver boleto'), findsOneWidget);
  });
}
