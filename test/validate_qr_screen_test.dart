import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';
import 'package:tosabus_mobile/features/bookings/validate_qr_screen.dart';

class _ValidateQrMockClient extends http.BaseClient {
  _ValidateQrMockClient(this.statusCode, this.body);

  final int statusCode;
  final Map<String, dynamic> body;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(jsonEncode(body))]),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  testWidgets('ValidateQrScreen (T-20, RF-16) muestra boleto válido', (
    WidgetTester tester,
  ) async {
    final service = BookingService(
      api: ApiService(
        client: _ValidateQrMockClient(200, {
          'id': 'bol-1',
          'viajeId': 'viaje-1',
          'pasajeroId': 'pas-1',
          'numeroAsiento': 5,
          'estado': 'usado',
          'codigoQR': 'TSB-ABCD1234-EFGH5678',
          'creadoEn': '2026-12-03T10:00:00.000Z',
        }),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: ValidateQrScreen(
          driverId: 'cond-1',
          initialJourneyId: 'viaje-1',
          bookingService: service,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).first, 'TSB-ABCD1234-EFGH5678');
    await tester.tap(find.text('Validar boleto'));
    await tester.pumpAndSettle();

    expect(find.text('Boleto válido'), findsOneWidget);
  });

  testWidgets('ValidateQrScreen (T-20, RF-16) distingue boleto ya usado (409)', (
    WidgetTester tester,
  ) async {
    final service = BookingService(
      api: ApiService(
        client: _ValidateQrMockClient(409, {
          'message': 'El boleto ya fue usado',
        }),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: ValidateQrScreen(
          driverId: 'cond-1',
          initialJourneyId: 'viaje-1',
          bookingService: service,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).first, 'TSB-ABCD1234-EFGH5678');
    await tester.tap(find.text('Validar boleto'));
    await tester.pumpAndSettle();

    expect(find.text('Boleto usado'), findsOneWidget);
  });

  testWidgets('ValidateQrScreen (T-20, RF-16) distingue boleto inválido (400)', (
    WidgetTester tester,
  ) async {
    final service = BookingService(
      api: ApiService(
        client: _ValidateQrMockClient(400, {
          'message': 'El código QR no es válido para este boleto',
        }),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: ValidateQrScreen(
          driverId: 'cond-1',
          initialJourneyId: 'viaje-1',
          bookingService: service,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).first, 'TSB-00000000-00000000');
    await tester.tap(find.text('Validar boleto'));
    await tester.pumpAndSettle();

    expect(find.text('Boleto inválido'), findsOneWidget);
  });
}
