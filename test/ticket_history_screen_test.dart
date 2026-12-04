import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket_history_screen.dart';

class _HistoryMockClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final payload = jsonEncode([
      {
        'id': 'bol-1',
        'viajeId': 'v-prox',
        'pasajeroId': 'pas-1',
        'numeroAsiento': 4,
        'estado': 'emitido',
        'codigoQR': 'TSB-ABCD1234-EFGH5678',
        'creadoEn': '2026-12-03T10:00:00.000Z',
      },
      {
        'id': 'bol-2',
        'viajeId': 'v-pas',
        'pasajeroId': 'pas-1',
        'numeroAsiento': 8,
        'estado': 'usado',
        'creadoEn': '2026-11-20T10:00:00.000Z',
      },
      {
        'id': 'bol-3',
        'viajeId': 'v-canc',
        'pasajeroId': 'pas-1',
        'numeroAsiento': 11,
        'estado': 'cancelado',
        'creadoEn': '2026-11-18T10:00:00.000Z',
      },
    ]);
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(payload)]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  testWidgets('TicketHistoryScreen (T-19, RF-15) lista próximos y pasados y filtra', (
    WidgetTester tester,
  ) async {
    final service = BookingService(api: ApiService(client: _HistoryMockClient()));

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: TicketHistoryScreen(
          passengerId: 'pas-1',
          bookingService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Asiento 4'), findsOneWidget);
    expect(find.text('Asiento 8'), findsOneWidget);
    expect(find.text('Asiento 11'), findsOneWidget);

    await tester.tap(find.text('Próximos'));
    await tester.pumpAndSettle();
    expect(find.text('Asiento 4'), findsOneWidget);
    expect(find.text('Asiento 8'), findsNothing);

    await tester.tap(find.text('Pasados'));
    await tester.pumpAndSettle();
    expect(find.text('Asiento 4'), findsNothing);
    expect(find.text('Asiento 8'), findsOneWidget);
    expect(find.text('Asiento 11'), findsOneWidget);
  });
}
