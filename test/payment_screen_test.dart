import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/core/theme/tosabus_theme.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';
import 'package:tosabus_mobile/features/payments/payment_screen.dart';
import 'package:tosabus_mobile/features/payments/payments_service.dart';

class _PaymentFlowMockHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    late final Map<String, dynamic> payload;

    if (path.endsWith('/payments/iniciar')) {
      payload = {
        'id': 'pago-1',
        'boletoId': 'bol-1',
        'estado': 'pendiente',
        'referenciaExterna': 'TSB-TEST-123456',
        'modoPruebas': true,
      };
    } else if (path.endsWith('/payments/confirmar')) {
      payload = {
        'pagoId': 'pago-1',
        'boletoId': 'bol-1',
        'estadoPago': 'aprobado',
        'estadoBoleto': 'emitido',
        'codigoQR': 'TSB-ABCD1234-EFGH5678',
      };
    } else if (path.endsWith('/payments/rechazar')) {
      payload = {
        'pagoId': 'pago-1',
        'boletoId': 'bol-1',
        'estadoPago': 'rechazado',
        'estadoBoleto': 'reservado',
        'motivo': 'Fondos insuficientes (simulación de pruebas)',
        'puedeReintentar': true,
      };
    } else {
      payload = {
        'numeroComprobante': 'COMP-PAGO1',
        'pagoId': 'pago-1',
        'boletoId': 'bol-1',
        'referenciaExterna': 'TSB-TEST-123456',
        'codigoQR': 'TSB-ABCD1234-EFGH5678',
      };
    }

    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(jsonEncode(payload))]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  final reserva = Ticket(
    id: 'bol-1',
    journeyId: 'viaje-1',
    passengerId: 'pas-1',
    seatNumber: 5,
    status: TicketStatus.reservado,
  );

  testWidgets('PaymentScreen (T-33, RF-17, RF-20) procesa pago y muestra comprobante', (
    WidgetTester tester,
  ) async {
    final service = PaymentsService(
      api: ApiService(client: _PaymentFlowMockHttpClient()),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: PaymentScreen(
          ticket: reserva,
          amount: 2.50,
          paymentsService: service,
        ),
      ),
    );

    expect(find.text('Asiento #5'), findsOneWidget);
    expect(find.text('Total a pagar: \$2.50 USD'), findsOneWidget);

    await tester.tap(find.text('Pagar con pasarela (Pruebas)'));
    await tester.pumpAndSettle();

    expect(find.text('Pago aprobado'), findsOneWidget);
    expect(find.text('Comprobante: COMP-PAGO1'), findsOneWidget);
    expect(find.text('Boleto QR: TSB-ABCD1234-EFGH5678'), findsOneWidget);
  });

  testWidgets('PaymentScreen (T-33, RF-19) muestra motivo de rechazo y permite reintentar', (
    WidgetTester tester,
  ) async {
    final service = PaymentsService(
      api: ApiService(client: _PaymentFlowMockHttpClient()),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: tosabusTheme(),
        home: PaymentScreen(
          ticket: reserva,
          amount: 2.50,
          paymentsService: service,
        ),
      ),
    );

    await tester.tap(find.text('Simular rechazo de pasarela'));
    await tester.pumpAndSettle();

    expect(
      find.text('Fondos insuficientes (simulación de pruebas)'),
      findsOneWidget,
    );
    expect(find.text('Reintentar pago'), findsOneWidget);
  });
}
