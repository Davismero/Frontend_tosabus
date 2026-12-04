import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tosabus_mobile/core/api/api_service.dart';
import 'package:tosabus_mobile/features/bookings/booking_service.dart';
import 'package:tosabus_mobile/features/bookings/ticket.dart';

class _CancelMockHttpClient extends http.BaseClient {
  Uri? ultimaUrl;
  String? ultimoMetodo;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    ultimaUrl = request.url;
    ultimoMetodo = request.method;
    final body = jsonEncode({
      'id': 'bol-1',
      'viajeId': 'viaje-1',
      'pasajeroId': 'pas-1',
      'numeroAsiento': 5,
      'estado': 'cancelado',
      'creadoEn': '2026-12-03T10:00:00.000Z',
    });
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(body)]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  group('BookingService (T-18, RF-14)', () {
    test('cancelBooking llama a POST /bookings/:id/cancelar y devuelve Ticket cancelado', () async {
      final client = _CancelMockHttpClient();
      final service = BookingService(api: ApiService(client: client));

      final ticket = await service.cancelBooking('bol-1');

      expect(client.ultimoMetodo, 'POST');
      expect(client.ultimaUrl?.path, endsWith('/bookings/bol-1/cancelar'));
      expect(ticket.status, TicketStatus.cancelado);
      expect(ticket.canCancel, isFalse);
    });
  });
}
