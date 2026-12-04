import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/features/payments/payments_service.dart';

class _PaymentsMockHttpClient extends http.BaseClient {
  Uri? ultimaUrl;
  String? ultimoBody;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    ultimaUrl = request.url;
    if (request is http.Request) {
      ultimoBody = request.body;
    }

    final payload = jsonEncode({
      'id': 'pago-1',
      'pagoId': 'pago-1',
      'boletoId': 'bol-1',
      'numeroComprobante': 'COMP-PAGO1',
      'modoPruebas': true,
      'codigoQR': 'TSB-ABCD1234-EFGH5678',
    });
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(payload)]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  group('PaymentsService (T-33, RF-17 a RF-20)', () {
    test('envía clave de idempotencia al iniciar pago', () async {
      final client = _PaymentsMockHttpClient();
      final service = PaymentsService(api: ApiService(client: client));

      final res = await service.initiatePayment(
        ticketId: 'bol-1',
        amount: 2.5,
        idempotencyKey: 'idem-1',
      );

      expect(client.ultimaUrl?.path, endsWith('/payments/iniciar'));
      final body = jsonDecode(client.ultimoBody!) as Map<String, dynamic>;
      expect(body['boletoId'], 'bol-1');
      expect(body['claveIdempotencia'], 'idem-1');
      expect(res['modoPruebas'], isTrue);
    });

    test('confirma pago y consulta comprobante', () async {
      final client = _PaymentsMockHttpClient();
      final service = PaymentsService(api: ApiService(client: client));

      final conf = await service.confirmPayment(paymentId: 'pago-1');
      expect(client.ultimaUrl?.path, endsWith('/payments/confirmar'));
      expect(conf['codigoQR'], 'TSB-ABCD1234-EFGH5678');

      final comp = await service.getReceipt('pago-1');
      expect(client.ultimaUrl?.path, endsWith('/payments/pago-1/comprobante'));
      expect(comp['numeroComprobante'], 'COMP-PAGO1');
    });
  });
}
